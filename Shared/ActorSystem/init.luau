--!strict

local Types = require(script.Types)
local System = require(script.Core.System)
local Message = require(script.Core.Message)

export type Message = Types.Message
export type ActorRef = Types.ActorRef
export type ActorContext = Types.ActorContext
export type ActorDefinition = Types.ActorDefinition
export type ActorSystem = Types.ActorSystem
export type WorkerPool = Types.WorkerPool
export type MessagePriority = Types.MessagePriority
export type RestartStrategy = Types.RestartStrategy
export type SystemOptions = System.SystemOptions

local ActorSystem = {
	createSystem = System.new,
	newMessage = Message.new,
}

return ActorSystem
