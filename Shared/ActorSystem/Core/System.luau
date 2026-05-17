--!strict

local Types = require(script.Parent.Parent.Types)
local Actor = require(script.Parent.Actor)
local Registry = require(script.Parent.Registry)
local Supervisor = require(script.Parent.Supervisor)
local DeadLetterQueue = require(script.Parent.DeadLetterQueue)
local Scheduler = require(script.Parent.Scheduler)
local WorkerPool = require(script.Parent.WorkerPool)
local Logger = require(script.Parent.Parent.Utils.Logger)

export type System = Types.ActorSystem

local System = {}
System.__index = System

export type SystemOptions = {
	name: string?,
	deadLetterCapacity: number?,
	logLevel: string?,
}

function System.new(options: SystemOptions?): System
	local opts = options or {}
	local deadLetters = DeadLetterQueue.new(opts.deadLetterCapacity)
	local self = setmetatable({
		_name = opts.name or "ActorSystem",
		_registry = Registry.new(),
		_deadLetters = deadLetters,
		_supervisor = Supervisor.new(deadLetters),
		_scheduler = Scheduler.new(),
		_pools = {} :: { WorkerPool.WorkerPool },
		_actors = {} :: { [string]: Actor.Actor },
		_logger = Logger.new(opts.name or "ActorSystem", opts.logLevel),
		_alive = true,
	}, System)
	return (self :: any) :: System
end

function System:spawn(definition)
	assert(self._alive, "system is shut down")
	local actor = Actor.new(definition, self)
	self._actors[actor.id] = actor
	self._supervisor:watch(actor)
	actor.onStopped:connect(function()
		self._actors[actor.id] = nil
		self._registry:unregister(actor.name)
	end)
	actor:start()
	return actor.ref
end

function System:register(name, ref)
	self._registry:register(name, ref)
end

function System:resolve(name)
	return self._registry:resolve(name)
end

function System:broadcast(kind, payload)
	for _, actor in self._actors do
		actor.ref:send(kind, payload)
	end
end

function System:workerPool(name, size, definition)
	local pool = WorkerPool.new(name, size, definition, self)
	table.insert(self._pools, pool)
	return pool
end

function System:deadLetters()
	return self._deadLetters:snapshot()
end

function System:scheduler()
	return self._scheduler
end

function System:shutdown()
	if not self._alive then
		return
	end
	self._alive = false
	for _, pool in self._pools do
		pool:stop()
	end
	table.clear(self._pools)
	for _, actor in self._actors do
		actor:stop()
	end
	table.clear(self._actors)
	self._supervisor:stop()
	self._scheduler:stop()
end

return System
