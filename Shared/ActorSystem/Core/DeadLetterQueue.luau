--!strict

local Types = require(script.Parent.Parent.Types)

export type DeadLetterQueue = {
	push: (self: DeadLetterQueue, message: Types.Message, reason: string) -> (),
	snapshot: (self: DeadLetterQueue) -> { Types.Message },
	clear: (self: DeadLetterQueue) -> (),
	size: (self: DeadLetterQueue) -> number,
}

local DeadLetterQueue = {}
DeadLetterQueue.__index = DeadLetterQueue

local DEFAULT_MAX = 256

function DeadLetterQueue.new(maxSize: number?): DeadLetterQueue
	local self = setmetatable({
		_messages = {} :: { Types.Message },
		_max = maxSize or DEFAULT_MAX,
	}, DeadLetterQueue)
	return (self :: any) :: DeadLetterQueue
end

function DeadLetterQueue:push(message, reason)
	local entry = table.clone(message)
	entry.payload = { original = message.payload, reason = reason }
	table.insert(self._messages, entry)
	while #self._messages > self._max do
		table.remove(self._messages, 1)
	end
end

function DeadLetterQueue:snapshot()
	return table.clone(self._messages)
end

function DeadLetterQueue:clear()
	table.clear(self._messages)
end

function DeadLetterQueue:size()
	return #self._messages
end

return DeadLetterQueue
