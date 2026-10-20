-- Dependency-free Studio test runner. Install under ServerStorage.UnitTest.
local expect = {}

function expect.equal(actual, expected)
	assert(actual == expected, string.format("expected %s, got %s", tostring(expected), tostring(actual)))
end

function expect.truthy(value) assert(value, "expected a truthy value") end
function expect.falsy(value) assert(not value, "expected a falsy value") end

function expect.near(actual, expected, tolerance)
	tolerance = tolerance or 1e-6
	assert(type(actual) == "number" and actual == actual and math.abs(actual - expected) <= tolerance,
		string.format("expected %s within %s, got %s", tostring(expected), tostring(tolerance), tostring(actual)))
end

function expect.throws(callback)
	local ok, message = pcall(callback)
	assert(not ok, "expected an error")
	return tostring(message)
end

function expect.deepEqual(actual, expected)
	local function equal(a, b)
		if a == b then return true end
		if type(a) ~= "table" or type(b) ~= "table" then return false end
		for key, value in a do if not equal(value, b[key]) then return false end end
		for key in b do if a[key] == nil then return false end end
		return true
	end
	assert(equal(actual, expected), "tables differ")
end

local function runCase(callback, timeout)
	local done, success, message = false, false, nil
	local started = os.clock()
	local worker = task.spawn(function()
		success, message = xpcall(callback, debug.traceback)
		done = true
	end)
	while not done and os.clock() - started < timeout do task.wait() end
	if not done then
		task.cancel(worker)
		return false, "timed out after " .. timeout .. " seconds"
	end
	return success, message
end

return function(filter, timeout)
	local root = script.Parent
	local report = { run = 0, passed = 0, failed = 0, cases = {} }
	local cases = root.Cases:GetChildren()
	table.sort(cases, function(a, b) return a.Name < b.Name end)
	for _, caseModule in cases do
		if not caseModule:IsA("ModuleScript") or (filter and not caseModule.Name:find(filter, 1, true)) then continue end
		local context = { expect = expect, root = root }
		function context.test(name, callback)
			local success, message = runCase(callback, timeout or 5)
			report.run += 1
			if success then report.passed += 1 else report.failed += 1 end
			table.insert(report.cases, { module = caseModule.Name, name = name, passed = success, error = if success then nil else tostring(message) })
			if success then print("[PASS] " .. caseModule.Name .. " > " .. name)
			else warn("[FAIL] " .. caseModule.Name .. " > " .. name .. " | " .. tostring(message)) end
		end
		local success, message = pcall(function() require(caseModule)(context) end)
		if not success then context.test("case registration", function() error(message) end) end
	end
	print(string.format("[SUMMARY] %d run, %d passed, %d failed", report.run, report.passed, report.failed))
	return report
end
