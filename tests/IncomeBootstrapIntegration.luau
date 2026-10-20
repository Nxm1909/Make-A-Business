-- Executes the unchanged DataInit body in a test-only ModuleScript wrapper.
-- Global dependencies become wrapper locals; no loadstring or DataStore access.
return function()
	local root = script.Parent
	local Fixture = require(root.Support.IncomeFixture)
	local runBootstrap = require(root.Sources.DataInitUnderTest)
	local report = { run = 0, passed = 0, failed = 0, cases = {} }

	local function test(name, callback)
		local success, message = xpcall(callback, debug.traceback)
		report.run += 1
		if success then report.passed += 1 else report.failed += 1 end
		table.insert(report.cases, { name = name, passed = success, error = if success then nil else tostring(message) })
		if success then print("[PASS] IncomeBootstrap > " .. name)
		else warn("[FAIL] IncomeBootstrap > " .. name .. " | " .. tostring(message)) end
	end

	local function withBootstrap(count, callback)
		Fixture.with(root.Sources, function(f)
			local sessions, bindings, snapshots, restores = {}, {}, {}, {}
			for id = 1, count do
				local player, data = f:AddPlayer(id)
				data.Cash, data.SlotsOwned, data.FloorOwned = 1000, 1, 0
				local profile = f.Profiles[player]
				profile.OnSessionEnd = Fixture.signal()
				function profile:AddUserId(_) end
				function profile:Reconcile() end
				function profile:EndSession() self.OnSessionEnd:Fire() end
				function player:Kick(message) self.KickMessage = message end
				sessions["Player_" .. id] = profile
			end
			local store = {}
			function store:StartSessionAsync(key, _) return sessions[key] end
			local profileStore = { New = function(name, _) assert(name == "Test"); return store end }
			local base = {
				LoadExistedFloors = function(player) table.insert(restores, { player, "floors" }) end,
				LoadExistedTables = function(player) table.insert(restores, { player, "tables" }) end,
			}
			local function token(value, map) local key = {}; map[key] = value; return key end
			local values = {}
			local services = {
				DataService = { ProfileStore = token(profileStore, values), DataTemplate = token({}, values), DataManager = token(f.Data, values) },
				Core = { Base = token(base, values), UpgradeBoardServer = token({ FirstLoadUpgradeBoard = function() end }, values) },
				EconomyService = { IncomeService = token(f.Service, values) },
			}
			local storage = {
				Shared = { Data = { SetupData = token(f.Setups, values) }, Utils = { NPCUtils = token({ GetDataByIndexAndRarity = function() return nil end }, values) } },
				Remotes = { BaseEvents = { EmployeeMoneyBar = f.VisualRemote }, Inventory = { GetInventory = {
					FireClient = function(_, player, action, ...) table.insert(snapshots, { player, action, ... }) end,
				} } },
			}
			local serviceMap = { Players = f.Players, RunService = { Heartbeat = f.Heartbeat, IsStudio = function() return true end },
				ServerScriptService = { Services = services }, ReplicatedStorage = storage }
			local world = {}
			function world:GetService(name) return assert(serviceMap[name], "unexpected service " .. name) end
			function world:BindToClose(callback) table.insert(bindings, callback) end
			local environment = setmetatable({ game = world,
				require = function(key) return assert(values[key], "unexpected bootstrap dependency") end,
				Instance = { new = function(className, parent) return { ClassName = className, Parent = parent } end },
				task = { spawn = function(fn, ...) return fn(...) end },
				os = { time = function() return f.Now end },
			}, { __index = getfenv() })
			runBootstrap(environment)
			callback(f, bindings, snapshots, restores)
		end)
	end

	-- The real bootstrap must wire the income service before processing existing players.
	for _, count in { 1, 4 } do
		test("real DataInit starts one income scheduler for " .. count .. " sessions", function()
			withBootstrap(count, function(f, _, snapshots, restores)
				assert(f.Heartbeat:Count() == 1, "bootstrap created duplicate schedulers")
				assert(#snapshots == count and #restores == count * 2, "player initialization did not complete")
				f:Tick(2)
				for _, profile in f.Profiles do assert(profile.Data.UncollectedCash == 20, "wrong per-player earnings") end
			end)
		end)
	end

	-- Shutdown invokes the actual Stop function bound by the production script.
	test("real DataInit shutdown disconnects income and stops grants", function()
		withBootstrap(1, function(f, bindings)
			assert(#bindings == 1, "unexpected shutdown binding count")
			f:Tick(1); bindings[1](); f:Tick(10)
			assert(f.Heartbeat:Count() == 0 and #f.Grants == 0, "income continued after shutdown")
		end)
	end)

	return report
end
