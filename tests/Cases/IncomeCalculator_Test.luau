return function(t)
	local calculator = require(t.root.Sources.IncomeCalculator)
	local expect = t.expect
	local function rate(power, cooldown, multiplier, reduction)
		return calculator.GetRate({ Power = power, Cooldown = cooldown }, { MoneyMultiply = multiplier, CooldownReduction = reduction })
	end

	-- Setup bonuses affect both cycle duration and raw cycle earnings.
	t.test("applies setup multiplier and percentage cooldown reduction", function()
		local result = rate(25, 0.8, 1.05, 10)
		expect.near(result.Cooldown, 0.72)
		expect.near(result.MoneyPerCycle, 26.25)
	end)

	-- Older setup records may omit a reduction; zero income is still valid.
	t.test("defaults an omitted reduction to zero and accepts zero earnings", function()
		expect.deepEqual(rate(0, 1, 1, nil), { Cooldown = 1, MoneyPerCycle = 0 })
	end)

	-- Invalid employee values cannot create NaN, infinity or a zero cycle.
	for _, invalid in { 0, -1, math.huge, -math.huge, 0/0 } do
		t.test("rejects invalid employee cooldown " .. tostring(invalid), function()
			expect.falsy(rate(20, invalid, 1, 0))
		end)
	end

	-- Invalid bonus or money records are skipped, rather than paid as invalid currency.
	for _, values in { {-1, 1, 1, 0}, {math.huge, 1, 1, 0}, {20, 1, -1, 0},
		{20, 1, math.huge, 0}, {20, 1, 1, -1}, {20, 1, 1, 100}, {20, 1, 1, 101} } do
		t.test("rejects invalid rate inputs " .. table.concat(values, ","), function()
			expect.falsy(rate(table.unpack(values)))
		end)
	end

	-- First join is not an offline session, and future timestamps cannot deduct money.
	t.test("returns zero offline duration for first join and future timestamps", function()
		expect.equal(calculator.GetOfflineDuration(0, 100000), 0)
		expect.equal(calculator.GetOfflineDuration(100001, 100000), 0)
	end)

	-- Offline eligibility is capped at eight hours.
	t.test("caps offline time at eight hours", function()
		expect.equal(calculator.GetOfflineDuration(100000, 100060), 60)
		expect.equal(calculator.GetOfflineDuration(1, 100000), 28800)
	end)

	-- Offline uses fractional cycles; rounding belongs to the aggregate caller.
	t.test("keeps fractional offline earnings until aggregation", function()
		expect.near(calculator.CalculateOffline(rate(25, 1, 1.05, 0), 0.5), 13.125)
	end)

	-- Preserve the old offline-only minimum without slowing valid short online cycles.
	t.test("preserves the offline minimum cooldown of 0.1 seconds", function()
		local result = rate(10, 0.05, 1, 0)
		expect.equal(calculator.CalculateOffline(result, 1), 100)
		local money, _, cycles = calculator.Advance(result, nil, 0.5)
		expect.equal(money, 100); expect.equal(cycles, 10)
	end)

	-- No income is due until a full online cycle has completed.
	t.test("waits for a complete online cycle", function()
		local money, remaining, cycles = calculator.Advance(rate(20, 1, 1, 0), nil, 0.5)
		expect.equal(money, 0); expect.near(remaining, 0.5); expect.equal(cycles, 0)
	end)

	-- An exact boundary pays one cycle and begins a new full cycle.
	t.test("pays an exact cycle boundary once", function()
		local money, remaining, cycles = calculator.Advance(rate(20, 1, 1, 0), 0.5, 0.5)
		expect.equal(money, 20); expect.near(remaining, 1); expect.equal(cycles, 1)
	end)

	-- Short cooldowns can complete several cycles in a fixed tick.
	t.test("pays multiple cycles while carrying fractional progress", function()
		local money, remaining, cycles = calculator.Advance(rate(25, 0.2, 1.05, 0), nil, 0.5)
		expect.equal(money, 52); expect.near(remaining, 0.1); expect.equal(cycles, 2)
	end)

	-- The next tick consumes the remainder rather than discarding it.
	t.test("carries remaining time between ticks", function()
		local result = rate(20, 0.8, 1, 0)
		local _, remaining = calculator.Advance(result, nil, 0.5)
		local money, nextRemaining = calculator.Advance(result, remaining, 0.5)
		expect.equal(money, 20); expect.near(nextRemaining, 0.6)
	end)
end
