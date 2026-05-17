--!strict

local Types = require(script.Parent.Parent.Types)
local Actor = require(script.Parent.Actor)
local Logger = require(script.Parent.Parent.Utils.Logger)

export type Supervisor = {
	watch: (self: Supervisor, actor: Actor.Actor) -> (),
	unwatch: (self: Supervisor, actor: Actor.Actor) -> (),
	stop: (self: Supervisor) -> (),
}

local Supervisor = {}
Supervisor.__index = Supervisor

function Supervisor.new(deadLetters: any): Supervisor
	local self = setmetatable({
		_watched = {} :: { [string]: Actor.Actor },
		_connections = {} :: { [string]: { any } },
		_logger = Logger.new("Supervisor"),
		_deadLetters = deadLetters,
	}, Supervisor)
	return (self :: any) :: Supervisor
end

function Supervisor:watch(actor)
	if self._watched[actor.id] then
		return
	end
	self._watched[actor.id] = actor

	local connections = {}
	table.insert(connections, actor.onError:connect(function(_, message, err)
		self._logger:error(string.format(
			"actor '%s' failed handling '%s': %s",
			actor.name,
			message.kind,
			tostring(err)
		))
		if self._deadLetters then
			self._deadLetters:push(message, tostring(err))
		end
		actor:restart()
	end))
	table.insert(connections, actor.onStopped:connect(function()
		self:unwatch(actor)
	end))
	self._connections[actor.id] = connections
end

function Supervisor:unwatch(actor)
	local connections = self._connections[actor.id]
	if connections then
		for _, connection in connections do
			connection:disconnect()
		end
	end
	self._connections[actor.id] = nil
	self._watched[actor.id] = nil
end

function Supervisor:stop()
	for id, connections in self._connections do
		for _, connection in connections do
			connection:disconnect()
		end
		self._connections[id] = nil
	end
	table.clear(self._watched)
end

return Supervisor
