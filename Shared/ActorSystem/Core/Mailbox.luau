--!strict

local Types = require(script.Parent.Parent.Types)
local PriorityQueue = require(script.Parent.Parent.Utils.PriorityQueue)
local Message = require(script.Parent.Message)

export type Mailbox = {
	enqueue: (self: Mailbox, message: Types.Message) -> boolean,
	dequeue: (self: Mailbox) -> Types.Message?,
	size: (self: Mailbox) -> number,
	isFull: (self: Mailbox) -> boolean,
	clear: (self: Mailbox) -> { Types.Message },
	capacity: (self: Mailbox) -> number,
}

local Mailbox = {}
Mailbox.__index = Mailbox

local DEFAULT_CAPACITY = 1024

function Mailbox.new(capacity: number?): Mailbox
	local self = setmetatable({
		_queue = PriorityQueue.new(),
		_capacity = capacity or DEFAULT_CAPACITY,
	}, Mailbox)
	return (self :: any) :: Mailbox
end

function Mailbox:enqueue(message)
	if self._queue:size() >= self._capacity then
		return false
	end
	self._queue:push(message, Message.weight(message.priority))
	return true
end

function Mailbox:dequeue()
	return self._queue:pop()
end

function Mailbox:size()
	return self._queue:size()
end

function Mailbox:capacity()
	return self._capacity
end

function Mailbox:isFull()
	return self._queue:size() >= self._capacity
end

function Mailbox:clear()
	local drained = {}
	while true do
		local message = self._queue:pop()
		if not message then
			break
		end
		table.insert(drained, message)
	end
	return drained
end

return Mailbox
