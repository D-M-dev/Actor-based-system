--!strict

export type ScheduledTask = {
	cancel: (self: ScheduledTask) -> (),
}

export type Scheduler = {
	schedule: (self: Scheduler, delay: number, callback: () -> ()) -> ScheduledTask,
	every: (self: Scheduler, interval: number, callback: () -> ()) -> ScheduledTask,
	defer: (self: Scheduler, callback: () -> ()) -> (),
	stop: (self: Scheduler) -> (),
}

local Scheduler = {}
Scheduler.__index = Scheduler

function Scheduler.new(): Scheduler
	local self = setmetatable({
		_alive = true,
		_threads = {} :: { [thread]: boolean },
	}, Scheduler)
	return (self :: any) :: Scheduler
end

local function track(self, thread: thread)
	self._threads[thread] = true
end

local function untrack(self, thread: thread)
	self._threads[thread] = nil
end

function Scheduler:schedule(delay, callback)
	local cancelled = false
	local thread = task.delay(delay, function()
		if cancelled or not self._alive then
			return
		end
		callback()
	end)
	track(self, thread)
	return {
		cancel = function()
			cancelled = true
			task.cancel(thread)
			untrack(self, thread)
		end,
	}
end

function Scheduler:every(interval, callback)
	local cancelled = false
	local thread = task.spawn(function()
		while not cancelled and self._alive do
			task.wait(interval)
			if cancelled or not self._alive then
				break
			end
			callback()
		end
	end)
	track(self, thread)
	return {
		cancel = function()
			cancelled = true
			untrack(self, thread)
		end,
	}
end

function Scheduler:defer(callback)
	if not self._alive then
		return
	end
	task.defer(callback)
end

function Scheduler:stop()
	self._alive = false
	for thread in self._threads do
		pcall(task.cancel, thread)
	end
	table.clear(self._threads)
end

return Scheduler
