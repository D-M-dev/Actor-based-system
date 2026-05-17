--!strict

local Uuid = {}

local CHARS = "0123456789abcdef"

local function randomHex(length: number): string
	local buffer = table.create(length)
	for index = 1, length do
		local pick = math.random(1, #CHARS)
		buffer[index] = string.sub(CHARS, pick, pick)
	end
	return table.concat(buffer)
end

function Uuid.new(): string
	return string.format(
		"%s-%s-%s-%s-%s",
		randomHex(8),
		randomHex(4),
		randomHex(4),
		randomHex(4),
		randomHex(12)
	)
end

function Uuid.short(): string
	return randomHex(12)
end

return Uuid
