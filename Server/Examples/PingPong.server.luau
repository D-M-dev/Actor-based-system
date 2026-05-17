--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActorSystem = require(ReplicatedStorage:WaitForChild("ActorSystem"))

local system = ActorSystem.createSystem({ name = "PingPongDemo" })

local pong = system:spawn({
	name = "Pong",
	initialState = { count = 0 },
	handlers = {
		ping = function(self, message)
			self.state.count += 1
			self.logger:info(string.format("pong received ping #%d", self.state.count))
			if message.sender then
				message.sender:send("pong", { count = self.state.count })
			end
		end,
	},
})

local ping = system:spawn({
	name = "Ping",
	handlers = {
		start = function(self, _)
			self.send(pong, "ping", nil)
		end,
		pong = function(self, message)
			self.logger:info(string.format("ping received pong #%d", message.payload.count))
			if message.payload.count < 5 then
				self.send(pong, "ping", nil)
			else
				self.system:shutdown()
			end
		end,
	},
})

ping:send("start", nil)
