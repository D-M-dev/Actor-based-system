--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActorSystem = require(ReplicatedStorage:WaitForChild("ActorSystem"))

local system = ActorSystem.createSystem({ name = "RequestResponseDemo" })

local calculator = system:spawn({
	name = "Calculator",
	handlers = {
		add = function(self, message)
			local payload = message.payload
			self.reply(message, payload.a + payload.b)
		end,
		multiply = function(self, message)
			local payload = message.payload
			self.reply(message, payload.a * payload.b)
		end,
	},
})

system:register("Calculator", calculator)

task.spawn(function()
	local client = system:spawn({
		name = "Client",
		handlers = {
			run = function(self, _)
				local ok, sum = self.request(calculator, "add", { a = 4, b = 5 }, 2)
				self.logger:info(string.format("4 + 5 = %s (ok=%s)", tostring(sum), tostring(ok)))

				local ok2, product = self.request(calculator, "multiply", { a = 6, b = 7 }, 2)
				self.logger:info(string.format("6 * 7 = %s (ok=%s)", tostring(product), tostring(ok2)))

				self.system:shutdown()
			end,
		},
	})
	client:send("run", nil)
end)
