--SERVICES--
local ServerStorage = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")

--MODULES--
local NPCData = require(RS.Shared.Data.NPCData)

local NPCUtils = {}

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

return NPCUtils
