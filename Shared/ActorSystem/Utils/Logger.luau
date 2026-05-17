--!strict

local Types = require(script.Parent.Parent.Types)

local Logger = {}
Logger.__index = Logger

local LEVELS = {
	debug = 10,
	info = 20,
	warn = 30,
	error = 40,
}

local DEFAULT_LEVEL = "info"

function Logger.new(scope: string, level: string?): Types.Logger
	local resolved = level or DEFAULT_LEVEL
	local threshold = LEVELS[resolved] or LEVELS.info
	local self = setmetatable({
		_scope = scope,
		_threshold = threshold,
	}, Logger)
	return (self :: any) :: Types.Logger
end

local function format(scope: string, level: string, message: string, ...: any): string
	local parts = { ... }
	local extra = ""
	if #parts > 0 then
		extra = " " .. table.concat(parts, " ")
	end
	return string.format("[ActorSystem][%s][%s] %s%s", scope, level, message, extra)
end

function Logger:debug(message, ...)
	if self._threshold <= LEVELS.debug then
		print(format(self._scope, "DEBUG", message, ...))
	end
end

function Logger:info(message, ...)
	if self._threshold <= LEVELS.info then
		print(format(self._scope, "INFO", message, ...))
	end
end

function Logger:warn(message, ...)
	if self._threshold <= LEVELS.warn then
		warn(format(self._scope, "WARN", message, ...))
	end
end

function Logger:error(message, ...)
	if self._threshold <= LEVELS.error then
		warn(format(self._scope, "ERROR", message, ...))
	end
end

return Logger
