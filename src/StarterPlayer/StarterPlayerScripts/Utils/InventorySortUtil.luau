local InventorySortUtil = {}

export type SortCategory = "Rarity" | "Power" | "Cooldown"

local CATEGORIES: { SortCategory } = { "Rarity", "Power", "Cooldown" }

local state = {
	categoryIndex = 1, -- 1: Rarity, 2: Power, 3: Cooldown
	isAscending = true, -- true: Ascending, false: Descending
}

function InventorySortUtil.GetCategory(): SortCategory
	return CATEGORIES[state.categoryIndex]
end

function InventorySortUtil.IsAscending(): boolean
	return state.isAscending
end

local function UpdateButtonUI(categoryButton: GuiButton, sortOrderButton: GuiButton)
	local catLabel = categoryButton:FindFirstChildOfClass("TextLabel")
	if catLabel then
		catLabel.Text = "SORT BY: " .. string.upper(InventorySortUtil.GetCategory())
	end

	local orderLabel = sortOrderButton:FindFirstChildOfClass("TextLabel")
	if orderLabel then
		orderLabel.Text = if state.isAscending then "Ascending" else "Descending"
	end
end

-- Hàm so sánh 2 thẻ theo thứ tự ưu tiên:
-- 1. Thẻ đang trang bị (IsEquipped == true) luôn đứng trước
-- 2. So sánh giá trị thuộc tính (sortBy) theo isAscending
-- 3. Tie-breaker: So sánh Name để thứ tự sắp xếp luôn ổn định
local function CompareCards(cardA: GuiObject, cardB: GuiObject, sortBy: string, isAscending: boolean): boolean
	local isEquippedA = cardA:GetAttribute("IsEquipped") == true
	local isEquippedB = cardB:GetAttribute("IsEquipped") == true

	if isEquippedA ~= isEquippedB then
		return isEquippedA
	end

	local valA = cardA:GetAttribute(sortBy) or 0
	local valB = cardB:GetAttribute(sortBy) or 0

	if valA ~= valB then
		return if isAscending then (valA < valB) else (valA > valB)
	end

	return cardA.Name < cardB.Name
end

-- Sắp xếp thẻ trong container (hoặc một mảng thẻ) và cập nhật LayoutOrder
function InventorySortUtil.Sort(containerOrList: Instance | { GuiObject }, sortBy: string?, isAscending: boolean?)
	local activeSortBy = sortBy or InventorySortUtil.GetCategory()
	local activeIsAscending = if isAscending ~= nil then isAscending else state.isAscending

	local cards: { GuiObject } = {}

	if typeof(containerOrList) == "table" then
		for _, item in ipairs(containerOrList) do
			if typeof(item) == "Instance" and item:IsA("GuiObject") then
				table.insert(cards, item)
			end
		end
	elseif typeof(containerOrList) == "Instance" then
		for _, child in ipairs(containerOrList:GetChildren()) do
			if child:IsA("GuiButton") and child.Name ~= "NPCCardTemplate" and child.Name ~= "ItemTemplate" then
				table.insert(cards, child)
			end
		end
	end

	table.sort(cards, function(cardA, cardB)
		return CompareCards(cardA, cardB, activeSortBy, activeIsAscending)
	end)

	for index, card in ipairs(cards) do
		card.LayoutOrder = index
	end
end

-- Khởi tạo và liên kết sự kiện click cho các nút Sort trên giao diện
function InventorySortUtil.Init(categoryButton: GuiButton, sortOrderButton: GuiButton, container: GuiObject)
	UpdateButtonUI(categoryButton, sortOrderButton)

	categoryButton.MouseButton1Click:Connect(function()
		state.categoryIndex = (state.categoryIndex % #CATEGORIES) + 1
		UpdateButtonUI(categoryButton, sortOrderButton)
		InventorySortUtil.Sort(container)
	end)

	sortOrderButton.MouseButton1Click:Connect(function()
		state.isAscending = not state.isAscending
		UpdateButtonUI(categoryButton, sortOrderButton)
		InventorySortUtil.Sort(container)
	end)
end

return InventorySortUtil
