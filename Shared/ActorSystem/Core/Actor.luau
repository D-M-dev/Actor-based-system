--!strict

local Types = require(script.Parent.Parent.Types)
local Mailbox = require(script.Parent.Mailbox)
local Message = require(script.Parent.Message)
local Uuid = require(script.Parent.Parent.Utils.Uuid)
local Logger = require(script.Parent.Parent.Utils.Logger)
local Signal = require(script.Parent.Parent.Utils.Signal)

export type Actor = {
	id: string,
	name: string,
	ref: Types.ActorRef,
	definition: Types.ActorDefinition,
	mailbox: Mailbox.Mailbox,
	state: { [string]: any },
	context: Types.ActorContext,
	alive: boolean,
	restarts: { number },
	processing: boolean,
	pendingReplies: { [string]: thread },
	onStopped: Signal.Signal<Actor>,
	onError: Signal.Signal<Actor, Types.Message, any>,
	deliver: (self: Actor, message: Types.Message) -> boolean,
	start: (self: Actor) -> (),
	stop: (self: Actor) -> (),
	restart: (self: Actor) -> (),
	resolveReply: (self: Actor, correlationId: string, payload: any) -> (),
}

local Actor = {}
Actor.__index = Actor

local DEFAULT_RESTART: Types.RestartStrategy = {
	maxRestarts = 5,
	withinSeconds = 30,
	backoffSeconds = 0.25,
}

local function buildContext(actor: Actor, system: Types.ActorSystem): Types.ActorContext
	local logger = Logger.new(actor.name)

	local context: Types.ActorContext
	context = {
		ref = actor.ref,
		state = actor.state,
		system = system,
		logger = logger,
		send = function(target, kind, payload, priority)
			local message = Message.new(kind, payload, actor.ref, priority);
			(target :: any):_deliver(message)
		end,
		reply = function(message, payload)
			if not message.sender or not message.correlationId then
				return
			end
			local replyMessage = Message.new("__reply__", {
				correlationId = message.correlationId,
				payload = payload,
			}, actor.ref, "High");
			(message.sender :: any):_deliver(replyMessage)
		end,
		request = function(target, kind, payload, timeout)
			return Actor.contextRequest(actor, target, kind, payload, timeout)
		end,
		spawn = function(definition)
			return system:spawn(definition)
		end,
		stop = function()
			actor:stop()
		end,
	}
	return context
end

function Actor.new(definition: Types.ActorDefinition, system: Types.ActorSystem): Actor
	local id = Uuid.new()
	local self = setmetatable({}, Actor) :: any

	self.id = id
	self.name = definition.name
	self.definition = definition
	self.mailbox = Mailbox.new(definition.mailboxCapacity)
	self.state = if definition.initialState then table.clone(definition.initialState) else {}
	self.alive = true
	self.restarts = {}
	self.processing = false
	self.pendingReplies = {}
	self.onStopped = Signal.new()
	self.onError = Signal.new()

	local ref: Types.ActorRef
	ref = {
		id = id,
		name = definition.name,
		send = function(_, kind, payload, priority)
			if not self.alive then
				return
			end
			local message = Message.new(kind, payload, nil, priority)
			self:deliver(message)
		end,
		request = function(_, kind, payload, timeout)
			return Actor.externalRequest(self, kind, payload, timeout)
		end,
		isAlive = function()
			return self.alive
		end,
		stop = function()
			self:stop()
		end,
	};
	(ref :: any)._deliver = function(message: Types.Message)
		self:deliver(message)
	end
	self.ref = ref
	self.context = buildContext(self, system)

	return (self :: any) :: Actor
end

function Actor.contextRequest(caller: Actor, targetRef: Types.ActorRef, kind: string, payload: any, timeout: number?)
	if not caller.alive then
		return false, "caller not alive"
	end
	local correlationId = Uuid.short()
	local thread = coroutine.running()
	local replied = false

	caller.pendingReplies[correlationId] = thread

	local message = Message.new(kind, payload, caller.ref, "Normal")
	message.correlationId = correlationId
	message.replyTo = caller.ref.id;
	(targetRef :: any):_deliver(message)

	local timer
	if timeout and timeout > 0 then
		timer = task.delay(timeout, function()
			if replied then
				return
			end
			caller.pendingReplies[correlationId] = nil
			task.spawn(thread, false, "timeout")
		end)
	end

	local ok, value = coroutine.yield()
	replied = true
	if timer then
		pcall(task.cancel, timer)
	end
	return ok, value
end

function Actor.externalRequest(target: Actor, kind: string, payload: any, timeout: number?)
	if not target.alive then
		return false, "actor not alive"
	end
	local correlationId = Uuid.short()
	local thread = coroutine.running()
	local replied = false
	local pseudoRef: Types.ActorRef
	pseudoRef = {
		id = "external:" .. correlationId,
		name = "__external__",
		send = function() end,
		request = function() return false, "not supported" end,
		isAlive = function() return not replied end,
		stop = function() end,
	};
	(pseudoRef :: any)._deliver = function(message: Types.Message)
		if message.kind == "__reply__" and message.payload and message.payload.correlationId == correlationId then
			if replied then
				return
			end
			replied = true
			task.spawn(thread, true, message.payload.payload)
		end
	end

	local message = Message.new(kind, payload, pseudoRef, "Normal")
	message.correlationId = correlationId
	message.replyTo = pseudoRef.id
	if not target.mailbox:enqueue(message) then
		return false, "mailbox full"
	end
	Actor.tick(target)

	local timer
	if timeout and timeout > 0 then
		timer = task.delay(timeout, function()
			if replied then
				return
			end
			replied = true
			task.spawn(thread, false, "timeout")
		end)
	end

	local ok, value = coroutine.yield()
	if timer then
		pcall(task.cancel, timer)
	end
	return ok, value
end

function Actor:resolveReply(correlationId, payload)
	local thread = self.pendingReplies[correlationId]
	if thread then
		self.pendingReplies[correlationId] = nil
		task.spawn(thread, true, payload)
	end
end

function Actor:deliver(message)
	if not self.alive then
		return false
	end
	if message.kind == "__reply__" and message.payload and message.payload.correlationId then
		self:resolveReply(message.payload.correlationId, message.payload.payload)
		return true
	end
	local ok = self.mailbox:enqueue(message)
	if ok then
		Actor.tick(self)
	end
	return ok
end

function Actor.tick(actor: Actor)
	if actor.processing or not actor.alive then
		return
	end
	actor.processing = true
	task.spawn(function()
		while actor.alive do
			local message = actor.mailbox:dequeue()
			if not message then
				break
			end
			Actor.dispatch(actor, message)
		end
		actor.processing = false
	end)
end

function Actor.dispatch(actor: Actor, message: Types.Message)
	local handler = actor.definition.handlers[message.kind]
	if not handler then
		actor.onError:fire(actor, message, "no handler for kind '" .. message.kind .. "'")
		return
	end
	local ok, err = xpcall(function()
		handler(actor.context, message)
	end, function(e)
		return debug.traceback(tostring(e), 2)
	end)
	if not ok then
		if actor.definition.onError then
			pcall(actor.definition.onError, actor.context, message, err)
		end
		actor.onError:fire(actor, message, err)
	end
end

function Actor:start()
	if self.definition.onStart then
		local ok, err = pcall(self.definition.onStart, self.context)
		if not ok then
			self.onError:fire(self, Message.new("__lifecycle_start__", nil), err)
		end
	end
end

function Actor:stop()
	if not self.alive then
		return
	end
	self.alive = false
	if self.definition.onStop then
		pcall(self.definition.onStop, self.context)
	end
	for correlationId, thread in self.pendingReplies do
		task.spawn(thread, false, "actor stopped")
		self.pendingReplies[correlationId] = nil
	end
	self.onStopped:fire(self)
end

function Actor:restart()
	local strategy = self.definition.restartStrategy or DEFAULT_RESTART
	local now = os.clock()
	local kept = {}
	for _, timestamp in self.restarts do
		if now - timestamp <= strategy.withinSeconds then
			table.insert(kept, timestamp)
		end
	end
	table.insert(kept, now)
	self.restarts = kept

	if #kept > strategy.maxRestarts then
		self:stop()
		return
	end

	task.wait(strategy.backoffSeconds)
	self.state = if self.definition.initialState then table.clone(self.definition.initialState) else {}
	self.context.state = self.state
	self.processing = false
	if self.definition.onRestart then
		pcall(self.definition.onRestart, self.context)
	end
	Actor.tick(self)
end

return Actor
