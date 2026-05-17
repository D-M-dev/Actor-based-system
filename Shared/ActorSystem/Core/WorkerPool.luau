--!strict

local Types = require(script.Parent.Parent.Types)

export type WorkerPool = Types.WorkerPool

local WorkerPool = {}
WorkerPool.__index = WorkerPool

function WorkerPool.new(
	name: string,
	size: number,
	definition: Types.ActorDefinition,
	system: Types.ActorSystem
): WorkerPool
	assert(size > 0, "worker pool size must be positive")

	local workers: { Types.ActorRef } = {}
	for index = 1, size do
		local workerDef = table.clone(definition)
		workerDef.name = string.format("%s#%d", name, index)
		workerDef.handlers = definition.handlers
		table.insert(workers, system:spawn(workerDef))
	end

	local self = setmetatable({
		_name = name,
		_workers = workers,
		_cursor = 0,
		_alive = true,
	}, WorkerPool)
	return (self :: any) :: WorkerPool
end

function WorkerPool:_next(): Types.ActorRef
	self._cursor = (self._cursor % #self._workers) + 1
	return self._workers[self._cursor]
end

function WorkerPool:dispatch(kind, payload, priority)
	if not self._alive then
		return
	end
	local worker = self:_next()
	worker:send(kind, payload, priority)
end

function WorkerPool:request(kind, payload, timeout)
	if not self._alive then
		return false, "pool stopped"
	end
	local worker = self:_next()
	return worker:request(kind, payload, timeout)
end

function WorkerPool:size()
	return #self._workers
end

function WorkerPool:stop()
	if not self._alive then
		return
	end
	self._alive = false
	for _, worker in self._workers do
		worker:stop()
	end
	table.clear(self._workers)
end

return WorkerPool
