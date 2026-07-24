--SERVICES--
local ServerStorage = game:GetService("ServerStorage")

--MODULES--
local NPCData = require(ServerStorage.Data.NPCData)

local NPCUtils = {}

function NPCUtils.GetDataByIndex(Index: string)
	for categoryName, categoryTable in pairs(NPCData) do
		if categoryName ~= "Rarity" and typeof(categoryTable) == "table" then
			if categoryTable[Index] then
				return categoryTable[Index]
			end
		end
	end
end
return NPCUtils
