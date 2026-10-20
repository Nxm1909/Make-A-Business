return function(t)
	local Fixture = require(t.root.Support.IncomeFixture)
	local runController = require(t.root.Sources.EmployeeVisualUnderTest)

	for _, variant in { "missing", 0.8, 40 } do
		t.test("income visual ignores legacy cooldown " .. tostring(variant), function()
			local holder = Instance.new("Folder")
			local playerGui = Instance.new("Folder", holder)
			local employee = Instance.new("Model", holder)
			employee.Name = "Employee"
			Instance.new("Part", employee).Name = "Head"
			employee:SetAttribute("Slot", 1)
			if variant ~= "missing" then employee:SetAttribute("Cooldown", variant) end
			local added = Fixture.signal()
			local tweenDurations, jobs = {}, {}
			local services = {
				ReplicatedStorage = { Remotes = {}, Assets = { UI = { EmployeeMoneyBar = t.root.Assets.EmployeeMoneyBar } } },
				StarterPlayer = {}, Players = { LocalPlayer = { PlayerGui = playerGui } },
				CollectionService = { GetTagged = function() return {} end, GetInstanceAddedSignal = function() return added end },
				TweenService = { Create = function(_, _, info, _)
					table.insert(tweenDurations, info.Time)
					return {} -- background presentation jobs are captured, not executed
				end },
			}
			local environment = {
				game = { GetService = function(_, name) return assert(services[name], name) end },
				task = { spawn = function(callback, ...) table.insert(jobs, { callback, ... }) end },
			}
			local success, message = xpcall(function()
				runController(environment)
				added:Fire(employee)
				local gui = playerGui:FindFirstChild("MoneyBar_Employee_1")
				t.expect.truthy(gui)
				t.expect.equal(gui.Adornee, employee.Head)
				t.expect.equal(tweenDurations[1], 0.5)
				t.expect.equal(#tweenDurations, 3)
				t.expect.equal(#jobs, 1)
				employee.Parent = nil
				task.wait() -- deliver the real ancestry signal before checking cleanup
				t.expect.equal(gui.Parent, nil)
			end, debug.traceback)
			employee:Destroy(); holder:Destroy()
			if not success then error(message, 0) end
		end)
	end
end
