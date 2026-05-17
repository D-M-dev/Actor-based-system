--!strict

export type PriorityQueue<T> = {
	push: (self: PriorityQueue<T>, value: T, priority: number) -> (),
	pop: (self: PriorityQueue<T>) -> T?,
	peek: (self: PriorityQueue<T>) -> T?,
	size: (self: PriorityQueue<T>) -> number,
	clear: (self: PriorityQueue<T>) -> (),
}

type Entry<T> = { value: T, priority: number, sequence: number }

local PriorityQueue = {}
PriorityQueue.__index = PriorityQueue

function PriorityQueue.new<T>(): PriorityQueue<T>
	local self = setmetatable({
		_heap = {} :: { Entry<T> },
		_sequence = 0,
	}, PriorityQueue)
	return (self :: any) :: PriorityQueue<T>
end

local function higher<T>(a: Entry<T>, b: Entry<T>): boolean
	if a.priority ~= b.priority then
		return a.priority > b.priority
	end
	return a.sequence < b.sequence
end

local function siftUp<T>(heap: { Entry<T> }, index: number)
	while index > 1 do
		local parent = index // 2
		if higher(heap[index], heap[parent]) then
			heap[index], heap[parent] = heap[parent], heap[index]
			index = parent
		else
			break
		end
	end
end

local function siftDown<T>(heap: { Entry<T> }, index: number)
	local size = #heap
	while true do
		local left = index * 2
		local right = left + 1
		local best = index
		if left <= size and higher(heap[left], heap[best]) then
			best = left
		end
		if right <= size and higher(heap[right], heap[best]) then
			best = right
		end
		if best == index then
			break
		end
		heap[index], heap[best] = heap[best], heap[index]
		index = best
	end
end

function PriorityQueue:push(value, priority)
	self._sequence += 1
	local entry = { value = value, priority = priority, sequence = self._sequence }
	table.insert(self._heap, entry)
	siftUp(self._heap, #self._heap)
end

function PriorityQueue:pop()
	local heap = self._heap
	if #heap == 0 then
		return nil
	end
	local top = heap[1]
	local last = table.remove(heap)
	if #heap > 0 and last then
		heap[1] = last
		siftDown(heap, 1)
	end
	return top.value
end

function PriorityQueue:peek()
	local top = self._heap[1]
	if top then
		return top.value
	end
	return nil
end

function PriorityQueue:size()
	return #self._heap
end

function PriorityQueue:clear()
	table.clear(self._heap)
end

return PriorityQueue
