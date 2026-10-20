--!strict
-- Money rules only. This module does not read player state or run gameplay.
local IncomeCalculator = {}

-- Power is the employee's money per second; legacy stats are ignored.
export type Employee = { Power: number }

local OFFLINE_CAP = 28800

local function isFinite(value: number): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function IncomeCalculator.GetRate(employee: Employee): number?
	if not isFinite(employee.Power) or employee.Power < 0 then
		return nil
	end
	return employee.Power
end

function IncomeCalculator.GetOfflineDuration(lastPlayed: number, now: number): number
	if not isFinite(lastPlayed) or lastPlayed <= 0 or not isFinite(now) then
		return 0
	end
	return math.clamp(now - lastPlayed, 0, OFFLINE_CAP)
end

function IncomeCalculator.CalculateOffline(rate: number, duration: number): number
	return rate * duration
end

function IncomeCalculator.Advance(rate: number, remainder: number?, elapsed: number): (number, number)
	local total = rate * elapsed + (remainder or 0)
	local amount = math.floor(total)
	return amount, total - amount
end

return IncomeCalculator
