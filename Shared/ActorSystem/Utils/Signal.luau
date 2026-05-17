--!strict

export type Connection = {
	disconnect: (self: Connection) -> (),
}

export type Signal<T...> = {
	connect: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	once: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	fire: (self: Signal<T...>, T...) -> (),
	wait: (self: Signal<T...>) -> T...,
	destroy: (self: Signal<T...>) -> (),
}

local Signal = {}
Signal.__index = Signal

function Signal.new<T...>(): Signal<T...>
	local self = setmetatable({
		_callbacks = {} :: { (T...) -> () },
		_alive = true,
	}, Signal)
	return (self :: any) :: Signal<T...>
end

function Signal:connect(callback)
	assert(self._alive, "Signal is destroyed")
	table.insert(self._callbacks, callback)
	local connection
	connection = {
		disconnect = function()
			local index = table.find(self._callbacks, callback)
			if index then
				table.remove(self._callbacks, index)
			end
		end,
	}
	return connection
end

function Signal:once(callback)
	local connection
	connection = self:connect(function(...)
		connection:disconnect()
		callback(...)
	end)
	return connection
end

function Signal:fire(...)
	if not self._alive then
		return
	end
	local snapshot = table.clone(self._callbacks)
	for _, callback in snapshot do
		task.spawn(callback, ...)
	end
end

function Signal:wait()
	local thread = coroutine.running()
	local connection
	connection = self:connect(function(...)
		connection:disconnect()
		task.spawn(thread, ...)
	end)
	return coroutine.yield()
end

function Signal:destroy()
	self._alive = false
	table.clear(self._callbacks)
end

return Signal
