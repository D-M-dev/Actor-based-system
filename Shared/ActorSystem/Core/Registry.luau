--!strict

local Types = require(script.Parent.Parent.Types)

export type Registry = {
	register: (self: Registry, name: string, ref: Types.ActorRef) -> (),
	unregister: (self: Registry, name: string) -> (),
	resolve: (self: Registry, name: string) -> Types.ActorRef?,
	all: (self: Registry) -> { [string]: Types.ActorRef },
}

local Registry = {}
Registry.__index = Registry

function Registry.new(): Registry
	local self = setmetatable({
		_actors = {} :: { [string]: Types.ActorRef },
	}, Registry)
	return (self :: any) :: Registry
end

function Registry:register(name, ref)
	assert(not self._actors[name], string.format("actor '%s' already registered", name))
	self._actors[name] = ref
end

function Registry:unregister(name)
	self._actors[name] = nil
end

function Registry:resolve(name)
	return self._actors[name]
end

function Registry:all()
	return table.clone(self._actors)
end

return Registry
