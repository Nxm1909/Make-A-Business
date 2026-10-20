--!strict
-- Money rules only. This module does not read player state or run gameplay.
local IncomeCalculator = {}

export type Employee = { Power: number, Cooldown: number }
export type Setup = { MoneyMultiply: number, CooldownReduction: number? }
export type Rate = { Cooldown: number, MoneyPerCycle: number }

local OFFLINE_CAP = 28800
local MIN_OFFLINE_COOLDOWN = 0.1

local function isFinite(value: number): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function IncomeCalculator.GetRate(employee: Employee, setup: Setup): Rate?
	local reduction = setup.CooldownReduction or 0
	if not isFinite(employee.Power) or employee.Power < 0
		or not isFinite(employee.Cooldown) or employee.Cooldown <= 0
		or not isFinite(setup.MoneyMultiply) or setup.MoneyMultiply < 0
		or not isFinite(reduction) or reduction < 0 or reduction >= 100 then
		return nil
	end
	local cooldown = employee.Cooldown * (1 - reduction / 100)
	local money = employee.Power * setup.MoneyMultiply
	if not isFinite(cooldown) or cooldown <= 0 or not isFinite(money) then
		return nil
	end
	return { Cooldown = cooldown, MoneyPerCycle = money }
end

function IncomeCalculator.GetOfflineDuration(lastPlayed: number, now: number): number
	if not isFinite(lastPlayed) or lastPlayed <= 0 or not isFinite(now) then
		return 0
	end
	return math.clamp(now - lastPlayed, 0, OFFLINE_CAP)
end

function IncomeCalculator.CalculateOffline(rate: Rate, duration: number): number
	-- Offline income historically uses fractional cycles with a 0.1s minimum.
	-- The caller rounds the total across all slots, not each slot individually.
	return duration / math.max(rate.Cooldown, MIN_OFFLINE_COOLDOWN) * rate.MoneyPerCycle
end

function IncomeCalculator.Advance(rate: Rate, remaining: number?, elapsed: number): (number, number, number)
	local nextRemaining = (remaining or rate.Cooldown) - elapsed
	if nextRemaining > 0 then
		return 0, nextRemaining, 0
	end
	local timePassed = rate.Cooldown - nextRemaining
	local cycles = math.floor(timePassed / rate.Cooldown)
	local leftover = timePassed % rate.Cooldown
	-- Online income rounds each completed cycle before multiplying by cycles.
	return math.floor(rate.MoneyPerCycle) * cycles, rate.Cooldown - leftover, cycles
end

return IncomeCalculator
