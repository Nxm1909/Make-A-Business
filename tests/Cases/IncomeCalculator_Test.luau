return function(t)
	local calculator = require(t.root.Sources.IncomeCalculator)
	local expect = t.expect

	t.test("Power is money per second", function()
		expect.equal(calculator.GetRate({ Power = 25 }), 25)
		expect.equal(calculator.CalculateOffline(25, 2), 50)
	end)

	t.test("legacy employee cooldown does not affect the rate", function()
		for _, cooldown in { 0, 0.8, 100, math.huge } do
			expect.equal(calculator.GetRate({ Power = 25, Cooldown = cooldown }), 25)
		end
	end)

	t.test("zero income is valid", function()
		expect.equal(calculator.GetRate({ Power = 0 }), 0)
	end)

	for _, invalid in { -1, math.huge, -math.huge, 0/0, "25", false } do
		t.test("rejects invalid Power " .. tostring(invalid), function()
			expect.equal(calculator.GetRate({ Power = invalid }), nil)
		end)
	end

	t.test("rejects missing Power", function()
		expect.equal(calculator.GetRate({}), nil)
	end)

	t.test("first join and future timestamps have no offline duration", function()
		expect.equal(calculator.GetOfflineDuration(0, 100000), 0)
		expect.equal(calculator.GetOfflineDuration(100001, 100000), 0)
	end)

	t.test("offline duration is capped at eight hours", function()
		expect.equal(calculator.GetOfflineDuration(100000, 100060), 60)
		expect.equal(calculator.GetOfflineDuration(1, 100000), 28800)
	end)

	t.test("invalid offline timestamps are ignored", function()
		expect.equal(calculator.GetOfflineDuration(0/0, 100000), 0)
		expect.equal(calculator.GetOfflineDuration(100000, math.huge), 0)
	end)

	t.test("offline keeps fractional money for aggregate rounding", function()
		expect.near(calculator.CalculateOffline(0.6, 1), 0.6)
	end)

	t.test("online income is proportional to elapsed time", function()
		local amount, remainder = calculator.Advance(25, nil, 0.5)
		expect.equal(amount, 12); expect.near(remainder, 0.5)
		amount, remainder = calculator.Advance(25, remainder, 0.5)
		expect.equal(amount, 13); expect.near(remainder, 0)
	end)

	t.test("fractional income survives multiple settlements", function()
		local total, remainder = 0, nil
		for _ = 1, 8 do
			local amount
			amount, remainder = calculator.Advance(0.25, remainder, 0.5)
			total += amount
		end
		expect.equal(total, 1); expect.near(remainder, 0)
	end)

	t.test("long frames pay their full duration", function()
		local amount, remainder = calculator.Advance(25, nil, 10)
		expect.equal(amount, 250); expect.near(remainder, 0)
	end)
end
