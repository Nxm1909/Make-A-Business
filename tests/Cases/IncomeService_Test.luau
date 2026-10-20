return function(t)
	local Fixture = require(t.root.Support.IncomeFixture)
	local expect = t.expect
	local function test(name, callback)
		t.test(name, function() Fixture.with(t.root.Sources, callback) end)
	end

	test("requires Init before use", function(f)
		expect.throws(f.Service.Start)
		expect.throws(function() f.Service.ProcessOfflineIncome({ UserId = 1 }) end)
	end)

	test("require and Init are inert and need no setup catalogue", function(f)
		f:AddPlayer(1); f:Init(); f:Tick(10)
		expect.equal(f.Heartbeat:Count(), 0); expect.equal(f.Removing:Count(), 0)
		expect.equal(#f.Grants, 0); expect.equal(#f.Visuals, 0)
	end)

	test("Start is idempotent", function(f)
		local _, data = f:AddPlayer(1)
		f:Start(); f.Service.Start(); f.Service.Start(); f:Tick(1)
		expect.equal(data.UncollectedCash, 20)
		expect.equal(f.Heartbeat:Count(), 1); expect.equal(f.Removing:Count(), 1)
	end)

	for _, count in { 1, 2, 4 } do
		test("each of " .. count .. " players receives Power per second", function(f)
			f:Start()
			for id = 1, count do f:AddPlayer(id); f.Service.Start() end
			f:Tick(1)
			for _, profile in f.Profiles do expect.equal(profile.Data.UncollectedCash, 20) end
			expect.equal(#f.Grants, count)
		end)
	end

	test("a late join does not multiply existing income", function(f)
		local _, first = f:AddPlayer(1); f:Start(); f:Tick(1)
		local _, second = f:AddPlayer(2); f.Service.Start(); f:Tick(1)
		expect.equal(first.UncollectedCash, 40); expect.equal(second.UncollectedCash, 20)
	end)

	test("batches frames without losing elapsed time", function(f)
		local _, data = f:AddPlayer(1); f:Start(); f:Tick(7, 0.125)
		expect.equal(data.UncollectedCash, 0)
		f:Tick(1, 0.125); expect.equal(data.UncollectedCash, 20)
	end)

	test("a long frame pays for its whole duration", function(f)
		local _, data = f:AddPlayer(1); f:Start(); f:Tick(1, 10)
		expect.equal(data.UncollectedCash, 200)
		expect.equal(#f.Visuals, 1)
	end)

	test("fractional frame duration carries into the next settlement", function(f)
		local _, data = f:AddPlayer(1); f:Start(); f:Tick(1, 0.75); f:Tick(1, 1.25)
		expect.equal(data.UncollectedCash, 40)
	end)

	test("preserves money pad and visual payload contracts", function(f)
		local player, data = f:AddPlayer(1)
		data.Slots = { ["2"] = data.Slots[1] }
		f:Start(); f:Tick(1)
		expect.deepEqual(f.Visuals, { { Player = player, Payload = { { SlotNum = 2, Amount = 20 } } } })
		expect.deepEqual(f.PadUpdates, { { Player = player, Amount = 20 } })
	end)

	test("multiple slots share one visual batch", function(f)
		local _, data = f:AddPlayer(1)
		data.NPCRecords.second = { Power = 30 }
		data.Slots[2] = { Setup = "Basic", Employee = "second" }
		f:Start(); f:Tick(1)
		expect.equal(data.UncollectedCash, 50); expect.equal(#f.Visuals, 1)
		local amounts = {}; for _, row in f.Visuals[1].Payload do amounts[row.SlotNum] = row.Amount end
		expect.deepEqual(amounts, { [1] = 20, [2] = 30 })
	end)

	test("skips profiles that are not ready", function(f)
		local player = f:AddPlayer(1); f.Profiles[player] = nil
		f:Start(); f:Tick(4); expect.equal(#f.Grants, 0)
	end)

	test("setup and employee are both placement conditions", function(f)
		local player, data = f:AddPlayer(1)
		data.LastPlayed = f.Now - 10
		data.Slots = { [1] = { Employee = "employee-1" }, [2] = { Setup = "Basic", Employee = "" } }
		f:Start(); f:Tick(4); f.Service.ProcessOfflineIncome(player)
		expect.equal(data.UncollectedCash, 0); expect.equal(#f.Visuals, 0)
	end)

	test("skips malformed slots and records", function(f)
		local _, data = f:AddPlayer(1)
		data.NPCRecords.bad = false
		data.Slots = { [1] = false, [2] = { Setup = "Basic", Employee = "missing" },
			[3] = { Setup = "Basic", Employee = "bad" }, ["invalid"] = { Setup = "Basic", Employee = "employee-1" } }
		f:Start(); f:Tick(4); expect.equal(#f.Grants, 0)
	end)

	test("legacy cooldown and setup identity never change income", function(f)
		local player, data, uuid = f:AddPlayer(1, 25)
		data.NPCRecords[uuid].Cooldown = 0.8
		data.Slots[1].Setup = "ExpensiveSetup"
		data.LastPlayed = f.Now - 2
		f:Start(); f:Tick(1); expect.equal(data.UncollectedCash, 25)
		f.Service.ProcessOfflineIncome(player); expect.equal(data.UncollectedCash, 75)
	end)

	test("missing cooldown remains eligible for online and offline income", function(f)
		local player, data = f:AddPlayer(1, 25)
		data.LastPlayed = f.Now - 1
		f:Start(); f:Tick(1); f.Service.ProcessOfflineIncome(player)
		expect.equal(data.UncollectedCash, 50)
	end)

	test("invalid Power is skipped in both income paths", function(f)
		local player, data, uuid = f:AddPlayer(1)
		data.NPCRecords[uuid].Power = math.huge; data.LastPlayed = f.Now - 10
		f:Start(); f:Tick(4); f.Service.ProcessOfflineIncome(player)
		expect.equal(data.UncollectedCash, 0); expect.equal(#f.Visuals, 0)
	end)

	test("fractional Power is retained between ticks", function(f)
		local _, data = f:AddPlayer(1, 0.5)
		f:Start(); f:Tick(1); expect.equal(data.UncollectedCash, 0)
		f:Tick(1); expect.equal(data.UncollectedCash, 1)
	end)

	test("replacement employees do not inherit fractional cash", function(f)
		local _, data, original = f:AddPlayer(1, 0.5)
		data.NPCRecords.replacement = { Power = 0.5 }
		f:Start(); f:Tick(1); data.Slots[1].Employee = "replacement"; f:Tick(1)
		expect.equal(data.UncollectedCash, 0)
		f:Tick(1); expect.equal(data.UncollectedCash, 1)
		data.Slots[1].Employee = original; f:Tick(1); expect.equal(data.UncollectedCash, 1)
	end)

	test("setup replacement preserves the employee's fractional cash", function(f)
		local _, data = f:AddPlayer(1, 0.5)
		f:Start(); f:Tick(1); data.Slots[1].Setup = "OtherSetup"; f:Tick(1)
		expect.equal(data.UncollectedCash, 1)
	end)

	test("unequipping discards fractional cash for that employee", function(f)
		local _, data, uuid = f:AddPlayer(1, 0.5)
		f:Start(); f:Tick(1); data.Slots[1].Employee = ""; f:Tick(1)
		data.Slots[1].Employee = uuid; f:Tick(1); expect.equal(data.UncollectedCash, 0)
	end)

	test("leaving removes fractional cash for the player", function(f)
		local player, data = f:AddPlayer(1, 0.5)
		f:Start(); f:Tick(1); f.Removing:Fire(player); f.PlayerList = {}; f:Tick(1)
		f.PlayerList = { player }; f:Tick(1); expect.equal(data.UncollectedCash, 0)
	end)

	test("Stop is idempotent and prevents further grants", function(f)
		local _, data = f:AddPlayer(1)
		f:Start(); f:Tick(1); f.Service.Stop(); f.Service.Stop(); f:Tick(10)
		expect.equal(data.UncollectedCash, 20)
		expect.equal(f.Heartbeat:Count(), 0); expect.equal(f.Removing:Count(), 0)
	end)

	test("restart resets fractional cash and partial scheduler time", function(f)
		local _, data = f:AddPlayer(1, 0.5)
		f:Start(); f:Tick(1); f.Heartbeat:Fire(0.25); f.Service.Stop(); f.Service.Start()
		f.Heartbeat:Fire(0.25); expect.equal(data.UncollectedCash, 0)
		f.Heartbeat:Fire(0.25); expect.equal(data.UncollectedCash, 0)
		f:Tick(1, 0.5); expect.equal(data.UncollectedCash, 0)
		f:Tick(1); expect.equal(data.UncollectedCash, 1)
		expect.equal(f.Heartbeat:Count(), 1); expect.equal(f.Removing:Count(), 1)
	end)

	test("Init while running is rejected", function(f)
		f:Start(); expect.throws(function() f.Service.Init(f.Dependencies) end)
	end)

	test("first join and future timestamps grant no offline money", function(f)
		local player, data = f:AddPlayer(1); f:Init()
		f.Service.ProcessOfflineIncome(player); data.LastPlayed = f.Now + 5; f.Service.ProcessOfflineIncome(player)
		expect.equal(#f.Grants, 0)
	end)

	test("offline income is capped at eight hours", function(f)
		local player, data = f:AddPlayer(1); data.LastPlayed = 1; f:Init()
		f.Service.ProcessOfflineIncome(player)
		expect.equal(data.UncollectedCash, 576000); expect.equal(#f.Grants, 1); expect.equal(#f.Visuals, 0)
	end)

	test("offline rounds after summing all eligible slots", function(f)
		local player, data = f:AddPlayer(1, 0.6)
		data.LastPlayed = f.Now - 1
		data.NPCRecords.second = { Power = 0.6 }; data.Slots[2] = { Setup = "Basic", Employee = "second" }
		f:Init(); f.Service.ProcessOfflineIncome(player)
		expect.equal(data.UncollectedCash, 1); expect.equal(#f.Grants, 1)
	end)

	test("does not pay or emit at half a second", function(f)
		local _, data = f:AddPlayer(1)
		f:Start(); f:Tick(1, 0.5)
		expect.equal(data.UncollectedCash, 0); expect.equal(#f.Visuals, 0)
		f:Tick(1, 0.5); expect.equal(data.UncollectedCash, 20); expect.equal(#f.Visuals, 1)
	end)

	test("retains partial seconds after a long frame", function(f)
		local _, data = f:AddPlayer(1)
		f:Start(); f:Tick(1, 1.75); expect.equal(data.UncollectedCash, 20)
		f:Tick(1, 0.25); expect.equal(data.UncollectedCash, 40)
	end)

	test("Create gives independent lifecycle and scheduler state", function(f)
		local _, data = f:AddPlayer(1)
		local other, heartbeat = f.Service.Create(), Fixture.signal()
		local dependencies = table.clone(f.Dependencies); dependencies.Heartbeat = heartbeat
		f:Start(); other.Init(dependencies); other.Start()
		f:Tick(1); expect.equal(data.UncollectedCash, 20)
		heartbeat:Fire(1); expect.equal(data.UncollectedCash, 40)
		other.Stop(); f:Tick(1); expect.equal(data.UncollectedCash, 60)
		expect.equal(f.Heartbeat:Count(), 1); expect.equal(heartbeat:Count(), 0)
	end)
end
