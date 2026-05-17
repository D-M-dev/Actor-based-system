--!strict

local Mailbox = require(script.Parent.Parent.Core.Mailbox)
local Message = require(script.Parent.Parent.Core.Message)
local Runner = require(script.Parent.Runner)

return {
	name = "Mailbox",
	cases = {
		{
			name = "respects capacity",
			run = function()
				local mailbox = Mailbox.new(2)
				Runner.assertTrue(mailbox:enqueue(Message.new("a", nil)))
				Runner.assertTrue(mailbox:enqueue(Message.new("b", nil)))
				Runner.assertEquals(mailbox:enqueue(Message.new("c", nil)), false)
				Runner.assertEquals(mailbox:size(), 2)
			end,
		},
		{
			name = "prioritizes critical messages",
			run = function()
				local mailbox = Mailbox.new()
				mailbox:enqueue(Message.new("normal", nil, nil, "Normal"))
				mailbox:enqueue(Message.new("critical", nil, nil, "Critical"))
				mailbox:enqueue(Message.new("low", nil, nil, "Low"))
				Runner.assertEquals(mailbox:dequeue().kind, "critical")
				Runner.assertEquals(mailbox:dequeue().kind, "normal")
				Runner.assertEquals(mailbox:dequeue().kind, "low")
			end,
		},
	},
}
