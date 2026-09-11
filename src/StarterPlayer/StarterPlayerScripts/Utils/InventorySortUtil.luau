local InventorySortUtil = {}

export type TabName = "Employees" | "Setups"
export type SortCategory = string

local TAB_CATEGORIES: { [TabName]: { SortCategory } } = {
	Employees = { "Rarity", "Power", "Cooldown" },
	Setups = { "Price", "Multiplier", "Cooldown", "Quantity" },
}

local state = {
	currentTab = "Setups",
	tabCategoryIndexes = {
		Employees = 1,
		Setups = 1,
	},
	isAscending = true,
	searchQuery = "",
	categoryButton = nil,
	sortOrderButton = nil,
	getActiveContainer = nil,
}

function InventorySortUtil.GetCategory(): SortCategory
	local list = TAB_CATEGORIES[state.currentTab] or TAB_CATEGORIES.Employees
	local index = state.tabCategoryIndexes[state.currentTab] or 1
	return list[index]
end

function InventorySortUtil.IsAscending(): boolean
	return state.isAscending
end

function InventorySortUtil.GetSearchQuery(): string
	return state.searchQuery
end

local function UpdateButtonUI()
	if state.categoryButton then
		local catLabel = state.categoryButton:FindFirstChildOfClass("TextLabel")
		if catLabel then
			catLabel.Text = "SORT BY: " .. string.upper(InventorySortUtil.GetCategory())
		end
	end

	if state.sortOrderButton then
		local orderLabel = state.sortOrderButton:FindFirstChildOfClass("TextLabel")
		if orderLabel then
			orderLabel.Text = if state.isAscending then "Ascending" else "Descending"
		end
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

-- Lọc thẻ theo chuỗi tìm kiếm (không phân biệt hoa/thường)
function InventorySortUtil.ApplySearch(container: GuiObject, query: string?)
	local activeQuery = if query ~= nil then query else state.searchQuery
	local lowerQuery = string.lower(activeQuery)
	local isQueryEmpty = (activeQuery == "")

	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("GuiButton") and child.Name ~= "NPCCardTemplate" and child.Name ~= "ItemTemplate" then
			if isQueryEmpty then
				child.Visible = true
			else
				local displayName = child:GetAttribute("DisplayName")
				if not displayName then
					local nameLabel = child:FindFirstChild("EmployeeName") or child:FindFirstChild("Name")
					displayName = if nameLabel and nameLabel:IsA("TextLabel") then nameLabel.Text else child.Name
				end
				local lowerName = string.lower(tostring(displayName))
				child.Visible = (string.find(lowerName, lowerQuery, 1, true) ~= nil)
			end
		end
	end
end

-- Sắp xếp thẻ trong container (hoặc mảng) và cập nhật LayoutOrder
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

-- Chuyển đổi tab đang hoạt động và cập nhật lại giao diện nút bấm + sort + search
function InventorySortUtil.SetCurrentTab(tabName: TabName, container: GuiObject)
	state.currentTab = tabName
	UpdateButtonUI()
	InventorySortUtil.Sort(container)
	InventorySortUtil.ApplySearch(container)
end

-- Khởi tạo toàn bộ hệ thống Sort & Search
function InventorySortUtil.Init(
	categoryButton: GuiButton,
	sortOrderButton: GuiButton,
	searchInput: TextBox,
	getActiveContainer: () -> GuiObject
)
	state.categoryButton = categoryButton
	state.sortOrderButton = sortOrderButton
	state.getActiveContainer = getActiveContainer

	UpdateButtonUI()

	-- Sự kiện click nút Category
	categoryButton.MouseButton1Click:Connect(function()
		local categories = TAB_CATEGORIES[state.currentTab] or TAB_CATEGORIES.Employees
		local currentIndex = state.tabCategoryIndexes[state.currentTab] or 1
		state.tabCategoryIndexes[state.currentTab] = (currentIndex % #categories) + 1

		UpdateButtonUI()
		local container = getActiveContainer()
		if container then
			InventorySortUtil.Sort(container)
			InventorySortUtil.ApplySearch(container)
		end
	end)

	-- Sự kiện click nút SortOrder (Ascending <-> Descending)
	sortOrderButton.MouseButton1Click:Connect(function()
		state.isAscending = not state.isAscending
		UpdateButtonUI()
		local container = getActiveContainer()
		if container then
			InventorySortUtil.Sort(container)
			InventorySortUtil.ApplySearch(container)
		end
	end)

	-- Sự kiện gõ tìm kiếm trong ô SearchBox (responsive theo từng ký tự)
	searchInput:GetPropertyChangedSignal("Text"):Connect(function()
		state.searchQuery = searchInput.Text
		local container = getActiveContainer()
		if container then
			InventorySortUtil.ApplySearch(container)
		end
	end)
end

return InventorySortUtil
