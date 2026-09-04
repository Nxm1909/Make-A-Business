local InventorySortUtil = {}

function InventorySortUtil.Sort(elementTable, sortBy: string, isAscending: boolean)
	table.sort(elementTable, function(a, b)
		local attributeA = a:GetAttribute(sortBy)
		local attributeB = b:GetAttribute(sortBy)

		if isAscending == false then
			return attributeA > attributeB
		else
			return attributeA < attributeB
		end
	end)

	--Set layoutOrder
	for index, card in ipairs(elementTable) do
		card.LayoutOrder = index
	end
end

return InventorySortUtil
