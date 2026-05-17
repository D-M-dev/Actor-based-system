--!strict

local Types = require(script.Parent.Parent.Types)
local Uuid = require(script.Parent.Parent.Utils.Uuid)

local Message = {}

local PRIORITY_WEIGHT = {
	Low = 10,
	Normal = 20,
	High = 30,
	Critical = 40,
}

function Message.weight(priority: Types.MessagePriority): number
	return PRIORITY_WEIGHT[priority] or PRIORITY_WEIGHT.Normal
end

function Message.new(
	kind: string,
	payload: any,
	sender: Types.ActorRef?,
	priority: Types.MessagePriority?
): Types.Message
	return {
		id = Uuid.short(),
		kind = kind,
		payload = payload,
		sender = sender,
		priority = priority or "Normal",
		timestamp = os.clock(),
		replyTo = nil,
		correlationId = nil,
	}
end

function Message.request(
	kind: string,
	payload: any,
	sender: Types.ActorRef?,
	replyTo: string,
	correlationId: string,
	priority: Types.MessagePriority?
): Types.Message
	local message = Message.new(kind, payload, sender, priority)
	message.replyTo = replyTo
	message.correlationId = correlationId
	return message
end

return Message
