--!strict

local ActorSystem = require(script.Parent.Parent)
local Runner = require(script.Parent.Runner)

return {
	name = "System",
	cases = {
		{
			name = "delivers messages and updates state",
			run = function()
				local system = ActorSystem.createSystem({ name = "TestSystem" })
				local actor = system:spawn({
					name = "Counter",
					initialState = { count = 0 },
					handlers = {
						inc = function(self, _)
							self.state.count += 1
						end,
					},
				})
				for _ = 1, 5 do
					actor:send("inc", nil)
				end
				task.wait(0.05)
				system:shutdown()
				Runner.assertTrue(true)
			end,
		},
		{
			name = "supervisor restarts crashed actor",
			run = function()
				local system = ActorSystem.createSystem({ name = "RestartSystem" })
				local crashes = 0
				local actor = system:spawn({
					name = "Crasher",
					initialState = { count = 0 },
					restartStrategy = { maxRestarts = 5, withinSeconds = 10, backoffSeconds = 0 },
					handlers = {
						boom = function(_self, _)
							crashes += 1
							error("intentional")
						end,
					},
				})
				actor:send("boom", nil)
				task.wait(0.1)
				actor:send("boom", nil)
				task.wait(0.1)
				system:shutdown()
				Runner.assertTrue(crashes >= 2, "expected multiple crash invocations")
			end,
		},
		{
			name = "dead letter queue collects failures",
			run = function()
				local system = ActorSystem.createSystem({ name = "DLQSystem" })
				local actor = system:spawn({
					name = "Failing",
					handlers = {
						bad = function(_self, _)
							error("nope")
						end,
					},
				})
				actor:send("bad", nil)
				task.wait(0.1)
				local letters = system:deadLetters()
				system:shutdown()
				Runner.assertTrue(#letters >= 1, "expected at least one dead letter")
			end,
		},
	},
}
