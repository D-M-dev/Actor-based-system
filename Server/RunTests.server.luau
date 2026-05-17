--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ActorSystemFolder = ReplicatedStorage:WaitForChild("ActorSystem")
local Tests = ActorSystemFolder:WaitForChild("Tests")
local Runner = require(Tests:WaitForChild("Runner"))

local suites = {
	require(Tests:WaitForChild("PriorityQueue.spec")),
	require(Tests:WaitForChild("Mailbox.spec")),
	require(Tests:WaitForChild("System.spec")),
}

Runner.run(suites)
