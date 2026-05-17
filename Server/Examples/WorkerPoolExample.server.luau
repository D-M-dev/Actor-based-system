--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActorSystem = require(ReplicatedStorage:WaitForChild("ActorSystem"))

local system = ActorSystem.createSystem({ name = "WorkerPoolDemo" })

local pool = system:workerPool("Hashers", 4, {
	name = "Hasher",
	handlers = {
		hash = function(self, message)
			local input: string = message.payload
			local total = 0
			for i = 1, #input do
				total = (total * 31 + string.byte(input, i)) % 1000003
			end
			self.reply(message, total)
		end,
	},
})

task.spawn(function()
	local coordinator = system:spawn({
		name = "Coordinator",
		handlers = {
			run = function(self, _)
				local inputs = { "actors", "are", "fun", "in", "Luau" }
				for _, input in inputs do
					local ok, hash = pool:request("hash", input, 1)
					self.logger:info(string.format("hash(%q)=%s ok=%s", input, tostring(hash), tostring(ok)))
				end
				self.system:shutdown()
			end,
		},
	})
	coordinator:send("run", nil)
end)
