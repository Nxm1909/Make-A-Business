--SERVICES--
local ServerStorage = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")

--MODULES--
local NPCData = require(RS.Shared.Data.NPCData)

local NPCUtils = {}

NPCUtils.PRICE_MULTIPLIER = 2
NPCUtils.MAX_LEVEL_UPGRADE = 10

function NPCUtils.GetDataByIndexAndRarity(index: string | number, rarity: string)
	-- for categoryName, categoryTable in pairs(NPCData) do
	-- 	if categoryName ~= "Rarity" and typeof(categoryTable) == "table" then
	-- 		if categoryTable[Index] then
	-- 			return categoryTable[Index]
	-- 		end
	-- 	end
	-- end

	local numeric = tonumber(index)
	if not numeric then
		return
	end
	local category = NPCData[rarity]
	if category then
		return category[index]
	end
	return nil
end
function NPCUtils.GetUpgradeCost(
	npcIndex: string,
	rarity: string,
	currentLevel: number,
	upgradeAmount: string,
	playerMoney: number?
): number
	local employeeBaseData = NPCUtils.GetDataByIndexAndRarity(npcIndex, rarity)
	if not employeeBaseData then
		warn("Employee base data not found")
		return
	end

	local defaultCost = employeeBaseData.Cost
	local upgradeCost = 0
	local levelsBought = 0

	if upgradeAmount == "x1" then
		upgradeCost = defaultCost * (NPCUtils.PRICE_MULTIPLIER ^ currentLevel)
		levelsBought = 1
	elseif upgradeAmount == "x5" then
		for i = currentLevel, currentLevel + 4 do
			if i >= NPCUtils.MAX_LEVEL_UPGRADE then
				break
			end

			upgradeCost += defaultCost * (NPCUtils.PRICE_MULTIPLIER ^ i)
			levelsBought += 1
		end
	elseif upgradeAmount == "Max" then
		local upgradeCostTemp = 0
		for i = currentLevel, NPCUtils.MAX_LEVEL_UPGRADE - 1 do
			upgradeCostTemp = defaultCost * (NPCUtils.PRICE_MULTIPLIER ^ i)
			if upgradeCost + upgradeCostTemp > playerMoney then
				break
			end
			levelsBought += 1
			upgradeCost += upgradeCostTemp
		end
	end

	return (upgradeCost > 0 and upgradeCost or 0), levelsBought
end
function NPCUtils.StatAtLevel(baseValue: number, maxValue: number, currentLevel: number): number
	local amountIncreaseEachUpgrade = (maxValue - baseValue) / (NPCUtils.MAX_LEVEL_UPGRADE - 1)
	--TODO: Sau nay khong cho upgrade dong deu theo tung level nua, tam thoi thi nhu the nay
	return math.floor(baseValue + (amountIncreaseEachUpgrade * (currentLevel - 1))) --Level bat dau tu 1 nen phai tru di 1
end
return NPCUtils
