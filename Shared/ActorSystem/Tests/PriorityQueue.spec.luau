--!strict

local PriorityQueue = require(script.Parent.Parent.Utils.PriorityQueue)
local Runner = require(script.Parent.Runner)

return {
	name = "PriorityQueue",
	cases = {
		{
			name = "pops higher priority first",
			run = function()
				local pq = PriorityQueue.new()
				pq:push("low", 1)
				pq:push("high", 10)
				pq:push("mid", 5)
				Runner.assertEquals(pq:pop(), "high")
				Runner.assertEquals(pq:pop(), "mid")
				Runner.assertEquals(pq:pop(), "low")
				Runner.assertEquals(pq:pop(), nil)
			end,
		},
		{
			name = "preserves FIFO for equal priorities",
			run = function()
				local pq = PriorityQueue.new()
				pq:push("a", 1)
				pq:push("b", 1)
				pq:push("c", 1)
				Runner.assertEquals(pq:pop(), "a")
				Runner.assertEquals(pq:pop(), "b")
				Runner.assertEquals(pq:pop(), "c")
			end,
		},
	},
}
