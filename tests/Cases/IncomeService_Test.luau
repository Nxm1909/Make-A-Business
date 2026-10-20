return function(t)
	local Fixture = require(t.root.Support.IncomeFixture)
	local expect = t.expect
	local function test(name, callback)
		t.test(name, function() Fixture.with(t.root.Sources, callback) end)
	end

	-- A service must be wired before it can start or process offline data.
	test("rejects use before Init", function(f)
		expect.throws(f.Service.Start)
		expect.throws(function() f.Service.ProcessOfflineIncome({ UserId = 1 }) end)
	end)

	-- Loading and initializing the module must not subscribe or grant money.
	test("require and Init are inert", function(f)
		f:AddPlayer(1); f:Init(); f:Tick(10)
		expect.equal(f.Heartbeat:Count(), 0); expect.equal(f.Removing:Count(), 0)
		expect.equal(#f.Grants, 0); expect.equal(#f.Visuals, 0)
	end)

	-- Repeated start requests must still create one server-wide scheduler.
	test("Start is idempotent", function(f)
		local _, data = f:AddPlayer(1)
		f:Start(); f.Service.Start(); f.Service.Start(); f:Tick(2)
		expect.equal(data.UncollectedCash, 20)
		expect.equal(f.Heartbeat:Count(), 1); expect.equal(f.Removing:Count(), 1)
	end)

	-- Player count and repeated start requests cannot multiply individual earnings.
	for _, count in { 1, 2, 4 } do
		test("pays each of " .. count .. " players once per cycle", function(f)
			f:Start()
			for id = 1, count do f:AddPlayer(id); f.Service.Start() end
			f:Tick(2)
			for _, profile in f.Profiles do expect.equal(profile.Data.UncollectedCash, 20) end
			expect.equal(#f.Grants, count)
		end)
	end

	-- Joining later must not accelerate an employee who was already earning.
	test("a late join does not accelerate existing players", function(f)
		local _, first = f:AddPlayer(1); f:Start(); f:Tick(1)
		local _, second = f:AddPlayer(2); f.Service.Start(); f:Tick(1)
		expect.equal(first.UncollectedCash, 20); expect.equal(second.UncollectedCash, 0)
		f:Tick(1); expect.equal(first.UncollectedCash, 20); expect.equal(second.UncollectedCash, 20)
	end)

	-- Heartbeat frames below the fixed interval cannot trigger partial money ticks.
	test("accumulates frames into fixed half-second steps", function(f)
		local _, data = f:AddPlayer(1); f:Start(); f:Tick(7, 0.125)
		expect.equal(data.UncollectedCash, 0)
		f:Tick(1, 0.125); expect.equal(data.UncollectedCash, 20)
	end)

	-- This refactor preserves the old fixed-step policy rather than adding catch-up.
	test("a long frame advances only one fixed tick", function(f)
		local _, data = f:AddPlayer(1); f:Start(); f:Tick(1, 10)
		expect.equal(data.UncollectedCash, 0)
		f:Tick(1); expect.equal(data.UncollectedCash, 20)
	end)

	-- The existing client must receive numeric slot IDs and a batched visual payload.
	test("preserves the visual and money-pad notification contracts", function(f)
		local player, data = f:AddPlayer(1)
		data.Slots = { ["2"] = data.Slots[1] }
		f:Start(); f:Tick(2)
		expect.deepEqual(f.Visuals, { { Player = player, Payload = { { SlotNum = 2, Amount = 20 } } } })
		expect.deepEqual(f.PadUpdates, { { Player = player, Amount = 20 } })
	end)

	-- Several slots due on the same tick share one visual batch for their player.
	test("batches visual updates across slots", function(f)
		local _, data = f:AddPlayer(1)
		data.NPCRecords.second = { Power = 30, Cooldown = 1 }
		data.Slots[2] = { Setup = "Basic", Employee = "second" }
		f:Start(); f:Tick(2)
		expect.equal(data.UncollectedCash, 50); expect.equal(#f.Visuals, 1)
		expect.equal(#f.Visuals[1].Payload, 2)
		local amounts = {}; for _, row in f.Visuals[1].Payload do amounts[row.SlotNum] = row.Amount end
		expect.deepEqual(amounts, { [1] = 20, [2] = 30 })
	end)

	-- A missing profile is normal while a player is loading.
	test("skips players whose profile is not ready", function(f)
		local player = f:AddPlayer(1); f.Profiles[player] = nil
		f:Start(); f:Tick(4); expect.equal(#f.Grants, 0)
	end)

	-- Bad slot shapes, missing references and malformed records cannot stop the scheduler.
	test("skips incomplete and malformed slots", function(f)
		local _, data, uuid = f:AddPlayer(1)
		data.NPCRecords.bad = false
		data.Slots = { [1] = false, [2] = { Setup = "Basic" }, [3] = { Setup = "missing", Employee = uuid },
			[4] = { Setup = "Basic", Employee = "missing" }, [5] = { Setup = "Basic", Employee = "bad" },
			["not-a-slot"] = { Setup = "Basic", Employee = uuid } }
		f:Start(); f:Tick(4); expect.equal(#f.Grants, 0); expect.equal(#f.Visuals, 0)
	end)

	-- Invalid cooldowns must be skipped in online and offline paths alike.
	test("invalid cooldowns cannot grant invalid currency", function(f)
		local player, data = f:AddPlayer(1, 0)
		data.LastPlayed = f.Now - 10
		f:Start(); f:Tick(4); f.Service.ProcessOfflineIncome(player)
		expect.equal(data.UncollectedCash, 0); expect.equal(#f.Visuals, 0)
	end)

	-- Equipping a different employee starts that employee's own full cycle.
	test("replacement employees do not inherit the previous timer", function(f)
		local _, data, original = f:AddPlayer(1)
		data.NPCRecords.replacement = { Power = 40, Cooldown = 1 }
		f:Start(); f:Tick(1); data.Slots[1].Employee = "replacement"; f:Tick(1)
		expect.equal(data.UncollectedCash, 0)
		f:Tick(1); expect.equal(data.UncollectedCash, 40)
		data.Slots[1].Employee = original; f:Tick(1); expect.equal(data.UncollectedCash, 40)
	end)

	-- Changing setup uses current bonuses while preserving that UUID's existing remainder.
	test("uses the current setup when an employee completes a cycle", function(f)
		local _, data = f:AddPlayer(1)
		f.Setups.Boost = { MoneyMultiply = 2, CooldownReduction = 0 }
		f:Start(); f:Tick(1); data.Slots[1].Setup = "Boost"; f:Tick(1)
		expect.equal(data.UncollectedCash, 40)
	end)

	-- An absent employee's stale progress must not survive removal and re-equip.
	test("unequipping removes the employee timer", function(f)
		local _, data, uuid = f:AddPlayer(1)
		f:Start(); f:Tick(1); data.Slots[1].Employee = ""; f:Tick(1)
		data.Slots[1].Employee = uuid; f:Tick(1)
		expect.equal(data.UncollectedCash, 0)
	end)

	-- Cleanup is keyed by player, so returning with the same ID cannot inherit old progress.
	test("leaving removes player timers", function(f)
		local player, data = f:AddPlayer(1)
		f:Start(); f:Tick(1); f.Removing:Fire(player); f.PlayerList = {}; f:Tick(2)
		f.PlayerList = { player }; f:Tick(1); expect.equal(data.UncollectedCash, 0)
		f:Tick(1); expect.equal(data.UncollectedCash, 20)
	end)

	-- Repeated shutdown is safe and leaves no active signal listeners.
	test("Stop is idempotent and prevents further updates", function(f)
		local _, data = f:AddPlayer(1)
		f:Start(); f:Tick(1); f.Service.Stop(); f.Service.Stop(); f:Tick(10)
		expect.equal(data.UncollectedCash, 0)
		expect.equal(f.Heartbeat:Count(), 0); expect.equal(f.Removing:Count(), 0)
	end)

	-- Restarting resets both employee progress and the scheduler's partial frame.
	test("restart starts fresh without duplicate listeners", function(f)
		local _, data = f:AddPlayer(1)
		f:Start(); f:Tick(1); f.Heartbeat:Fire(0.25); f.Service.Stop(); f.Service.Start()
		f.Heartbeat:Fire(0.25); expect.equal(data.UncollectedCash, 0)
		f.Heartbeat:Fire(0.25); expect.equal(data.UncollectedCash, 0)
		f:Tick(1); expect.equal(data.UncollectedCash, 20)
		expect.equal(f.Heartbeat:Count(), 1); expect.equal(f.Removing:Count(), 1)
	end)

	-- Rewiring a running service must fail rather than mixing dependencies.
	test("rejects Init while running", function(f)
		f:Start(); expect.throws(function() f.Service.Init(f.Dependencies) end)
	end)

	-- First join and future timestamps are not eligible for offline money.
	test("first join and future timestamps grant no offline money", function(f)
		local player, data = f:AddPlayer(1); f:Init()
		f.Service.ProcessOfflineIncome(player); data.LastPlayed = f.Now + 5; f.Service.ProcessOfflineIncome(player)
		expect.equal(#f.Grants, 0)
	end)

	-- Eight-hour capped offline money is added once through the existing data boundary.
	test("credits capped offline income once", function(f)
		local player, data = f:AddPlayer(1); data.LastPlayed = 1; f:Init()
		f.Service.ProcessOfflineIncome(player)
		expect.equal(data.UncollectedCash, 576000); expect.equal(#f.Grants, 1)
		expect.equal(#f.Visuals, 0)
	end)

	-- Fractional slot earnings are summed before the offline total is rounded.
	test("rounds offline income after summing slots", function(f)
		local player, data, uuid = f:AddPlayer(1, 1, 1)
		data.LastPlayed = f.Now - 1
		data.NPCRecords.second = table.clone(data.NPCRecords[uuid])
		data.Slots[2] = { Setup = "Basic", Employee = "second" }
		f.Setups.Basic.MoneyMultiply = 0.6; f:Init(); f.Service.ProcessOfflineIncome(player)
		expect.equal(data.UncollectedCash, 1); expect.equal(#f.Grants, 1)
	end)
end
