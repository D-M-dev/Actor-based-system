--!strict

export type Case = {
	name: string,
	run: () -> (),
}

export type Suite = {
	name: string,
	cases: { Case },
}

local Runner = {}

local function format(suite: string, case: string): string
	return string.format("[%s :: %s]", suite, case)
end

function Runner.run(suites: { Suite }): boolean
	local passed = 0
	local failed = 0
	local failures: { string } = {}

	for _, suite in suites do
		for _, case in suite.cases do
			local ok, err = xpcall(case.run, function(e)
				return debug.traceback(tostring(e), 2)
			end)
			if ok then
				passed += 1
				print(string.format("PASS %s", format(suite.name, case.name)))
			else
				failed += 1
				local message = string.format("FAIL %s\n%s", format(suite.name, case.name), tostring(err))
				table.insert(failures, message)
				warn(message)
			end
		end
	end

	print(string.format("Results: %d passed, %d failed", passed, failed))
	return failed == 0
end

function Runner.assertEquals(actual: any, expected: any, label: string?)
	if actual ~= expected then
		error(string.format(
			"assertion failed (%s): expected %s, got %s",
			label or "equals",
			tostring(expected),
			tostring(actual)
		), 2)
	end
end

function Runner.assertTrue(value: any, label: string?)
	if not value then
		error(string.format("assertion failed (%s): expected truthy", label or "true"), 2)
	end
end

return Runner
