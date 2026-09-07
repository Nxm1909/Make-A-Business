local CardUtil = {}

local RARITY_WEIGHT = {
	["Common"] = 1,
	["UnCommon"] = 2,
	["Uncommon"] = 2,
	["Rare"] = 3,
	["Epic"] = 4,
	["Legend"] = 5,
	["Legendary"] = 5,
	["Mythic"] = 6,
}

function CardUtil.SetAttribute(attributeName: string, value: any, uiElement)
	if attributeName == "Rarity" then
		local _rarityValue = tostring(value)
		local _rarityWeight = RARITY_WEIGHT[_rarityValue]
		uiElement:SetAttribute(attributeName, _rarityWeight)
	else
		uiElement:SetAttribute(attributeName, value)
	end
end

return CardUtil
