--Services
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local StarterPlayer = game:GetService("StarterPlayer")

--Utils
local npcDataUtil = require(RS.Shared.Utils.NPCUtils)
local ClientNPCStore = require(StarterPlayer.StarterPlayerScripts.Controllers.ClientNPCStore)
local CardUtil = require(StarterPlayer.StarterPlayerScripts.Utils.CardUtil)
local InventorySortUtil = require(StarterPlayer.StarterPlayerScripts.Utils.InventorySortUtil)

--Objects data
local setupData = require(RS.Shared.Data.SetupData)
local npcData = require(RS.Shared.Data.NPCData)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local inventoryUI = playerGui:WaitForChild("Inventory")
local containerFrame = inventoryUI.Main:WaitForChild("HolderFrame").ContainerFrame
local mainInventory = containerFrame:WaitForChild("MainInventory")
local setupDetailFrame = containerFrame:WaitForChild("SetupDetailFrame")
local npcDetailFrame = containerFrame:WaitForChild("NPCDetailFrame")
local setupsHolder = mainInventory.SetupsHolder
local employeesHolder = mainInventory.EmployeesHolder
local templateItem = setupsHolder:FindFirstChild("ItemTemplate")
local npcCardTemplate = employeesHolder:FindFirstChild("NPCCardTemplate")

-- Ánh xạ UUID -> Card UI (đã loại bỏ để chuyển sang gộp nhóm)

--VARIBALES--
local LAYOUT_POSITIONS = {
	MAIN_CENTER = UDim2.new(0.05, 0, 0, 0),
	DETAIL_FRAME_SHIFTED = UDim2.new(0.89, 0, 0.231, 0),
	DETAIL_FRAME = UDim2.new(0.769, 0, 0.231, 0),
}

local currentSelectedItemIndex: string? = nil
local currentSelectedItemType: string? = nil

--UTILS--
local NPCDataUtil = require(RS.Shared.Utils.NPCUtils)

local function changeTabButtonUI(button: ImageButton, activeState: boolean)
	local activeID = button:GetAttribute("ActiveID")
	local inActiveID = button:GetAttribute("InActiveID")

	if activeState == true then
		button.Image = activeID
	elseif activeState == false then
		button.Image = inActiveID
	end
end

local InventoryController = {}

InventoryController.ReplacedTarget = nil

function InventoryController.OpenInventory()
	local openButton = inventoryUI.Main:WaitForChild("btn_open")
	local holderFrame = inventoryUI.Main.HolderFrame

	openButton.MouseButton1Click:Connect(function()
		inventoryUI.Main.Enabled = true
		holderFrame.Visible = true
		openButton.Visible = false
	end)
end

local function SetUILayoutState(isDetailOpen: boolean, itemType: string?)
	local tweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

	if itemType then
		-- Chỉ tác động đến frame của đúng loại đang chọn
		local detailFrame = (itemType == "Setup") and setupDetailFrame or npcDetailFrame
		local targetPos = isDetailOpen and LAYOUT_POSITIONS.DETAIL_FRAME_SHIFTED or LAYOUT_POSITIONS.DETAIL_FRAME
		TweenService:Create(detailFrame, tweenInfo, { Position = targetPos }):Play()
		detailFrame.Visible = isDetailOpen
	else
		-- Đóng tất cả (khi bấm nút Close Inventory)
		setupDetailFrame.Visible = false
		npcDetailFrame.Visible = false
		setupDetailFrame.Position = LAYOUT_POSITIONS.DETAIL_FRAME
		npcDetailFrame.Position = LAYOUT_POSITIONS.DETAIL_FRAME
		npcDetailFrame:SetAttribute("ActiveUUID", "")
	end
end

function InventoryController.CloseInventory()
	local openButton = inventoryUI.Main:WaitForChild("btn_open")
	local holderFrame = inventoryUI.Main.HolderFrame
	local closeButton = mainInventory.CloseButton

	closeButton.MouseButton1Click:Connect(function()
		holderFrame.Visible = false
		openButton.Visible = true
		--Close detailFrame va reset currentselectedItem
		SetUILayoutState(false, nil)
		currentSelectedItemIndex = nil
		currentSelectedItemType = nil
		InventoryController.ReplacedTarget = nil
	end)
end

local function HandleTabButtonSelected()
	local setupsTabButton = mainInventory.SetupsButton
	local employeesButton = mainInventory.EmployeesButton

	--SET SETUPS BUTTON AS DEFAULT--
	changeTabButtonUI(setupsTabButton, true)

	setupsTabButton.Activated:Connect(function()
		changeTabButtonUI(setupsTabButton, true)
		--turn off employee tab button--
		changeTabButtonUI(employeesButton, false)
		--Show the setups--
		setupsHolder.Visible = true
		employeesHolder.Visible = false
		--Close detailFrame va reset currentselectedItem
		SetUILayoutState(false, nil)
		currentSelectedItemIndex = nil
		InventorySortUtil.SetCurrentTab("Setups", setupsHolder)
	end)

	employeesButton.Activated:Connect(function()
		changeTabButtonUI(employeesButton, true)
		--turn off setups tab button--
		changeTabButtonUI(setupsTabButton, false)
		--Show the employees--
		setupsHolder.Visible = false
		employeesHolder.Visible = true
		--Close detailFrame va reset currentselectedItem
		SetUILayoutState(false, nil)
		currentSelectedItemIndex = nil
		InventorySortUtil.SetCurrentTab("Employees", employeesHolder)
	end)
end

local function CreateDetailPanel(itemIndex: string, itemType: string)
	--Tu dong lay itemData tu itemIndex
	if itemType == "Setup" then
		local itemInfo = setupData[itemIndex]
		if not itemInfo then
			return
		end

		setupDetailFrame.CashFrame.CashMultiply.Text = "x" .. (itemInfo.MoneyMultiply or 1)
		setupDetailFrame.CooldownFrame.Cooldown.Text = "-" .. (itemInfo.CooldownReduciton or 0) .. "%"
		setupDetailFrame.ImageFrame.ItemImage.Image = itemInfo.Image
		setupDetailFrame.ItemName.Text = itemInfo.Name
	elseif itemType == "NPC" then
		local npcRecord = ClientNPCStore.GetRecord(itemIndex)
		if not npcRecord then
			return
		end
		local npcBaseData = npcDataUtil.GetDataByIndexAndRarity(npcRecord.Index, npcRecord.Rarity)

		npcDetailFrame.CashFrame.Power.Text = (npcRecord.Power or 1)
		npcDetailFrame.CooldownFrame.Cooldown.Text = (npcRecord.Cooldown or 0) .. "%"
		npcDetailFrame.ImageFrame.ItemImage.Image = npcBaseData.Image
		npcDetailFrame.ItemName.Text = npcBaseData.Model

		local statusText = npcDetailFrame:FindFirstChild("StatusText")
		if statusText then
			if npcRecord.isEquipped then
				statusText.Visible = true
				statusText.Text = "Equipped at Slot : " .. tostring(npcRecord.EquippedSlot)
				npcDetailFrame.PlaceButton.Visible = false
			else
				statusText.Visible = false
				npcDetailFrame.PlaceButton.Visible = true
			end
		end
	end
end

local function OnItemSelected(itemIndex: string, itemType: string)
	--Case1: player click the already selected item -> close detailPanel, reset variable
	if currentSelectedItemIndex == itemIndex then
		SetUILayoutState(false, itemType)
		currentSelectedItemIndex = nil
		currentSelectedItemType = nil
		npcDetailFrame:SetAttribute("ActiveUUID", "")
		return
	end

	--Case2: Player click on the item is not selected yet -> open detailPane, set variable
	if itemType == "NPC" then
		npcDetailFrame:SetAttribute("ActiveUUID", itemIndex)
	end
	currentSelectedItemIndex = itemIndex
	currentSelectedItemType = itemType
	CreateDetailPanel(itemIndex, itemType)
	SetUILayoutState(true, itemType)
end

function InventoryController.AddsetupCard(itemIndex: string, quantity: number) --Index trong setupData
	local existingItem = setupsHolder:FindFirstChild(itemIndex)

	-- Nếu quantity <= 0, xóa item khỏi UI
	if quantity <= 0 then
		if existingItem then
			if currentSelectedItemIndex == itemIndex then
				SetUILayoutState(false, "SetUp")
				currentSelectedItemIndex = nil
			end
			existingItem:Destroy()
		end
		return
	end

	if existingItem then
		local quantityLabel = existingItem:FindFirstChild("Quantity")
		local itemImage = existingItem:FindFirstChild("ItemImage")

		if quantityLabel and itemImage then
			quantityLabel.Text = "x" .. quantity
		end
		existingItem:SetAttribute("Quantity", quantity)
	else
		local newItem = templateItem:Clone() --This new item is a text button--
		newItem.Name = itemIndex
		newItem.Parent = setupsHolder
		newItem.Visible = true

		local quantityLabel = newItem:FindFirstChild("Quantity")
		local itemName = newItem:FindFirstChild("Name")
		local itemImage = newItem:FindFirstChild("ItemImage")

		local info = setupData[itemIndex]
		if info then
			CardUtil.SetAttribute("Price", info.Price, newItem)
			CardUtil.SetAttribute("Multiplier", info.MoneyMultiply, newItem)
			CardUtil.SetAttribute("Power", info.MoneyMultiply, newItem)
			CardUtil.SetAttribute("Cooldown", info.CooldownReduction, newItem)
			CardUtil.SetAttribute("Quantity", quantity, newItem)
			CardUtil.SetAttribute("DisplayName", info.Name, newItem)
		end

		if quantityLabel and itemImage then
			quantityLabel.Text = "x" .. quantity
			itemImage.Image = setupData[itemIndex].Image
			itemName.Text = setupData[itemIndex].Name
		end

		newItem.MouseButton1Click:Connect(function()
			OnItemSelected(itemIndex, "Setup")
		end)
	end

	InventorySortUtil.Sort(setupsHolder)
	InventorySortUtil.ApplySearch(setupsHolder)
end

local function SyncNPCCards()
	local equippedRecords = {}
	local unequippedGroups = {}
	local cardsArray = {} --Sử dụng để lưu ref tới các cards dưới dạng table index 1,2,3

	for uuid, record in pairs(ClientNPCStore.Records) do
		if record.isEquipped then
			table.insert(equippedRecords, { UUID = uuid, Record = record })
		else
			local groupKey = tostring(record.Index) .. "_" .. tostring(record.Rarity)
			if not unequippedGroups[groupKey] then
				unequippedGroups[groupKey] = {
					Count = 0,
					Index = record.Index,
					Rarity = record.Rarity,
				}
			end
			unequippedGroups[groupKey].Count += 1
		end
	end

	local activeCards = {}

	-- 1. Thẻ Đang Làm Việc (Equipped)
	for _, data in ipairs(equippedRecords) do
		local uuid = data.UUID
		local record = data.Record

		local card = employeesHolder:FindFirstChild(uuid)
		if not card then
			card = npcCardTemplate:Clone()
			card.Name = uuid
			card.Visible = true
			card.Parent = employeesHolder
			card.MouseButton1Click:Connect(function()
				OnItemSelected(uuid, "NPC")
			end)
		end

		activeCards[uuid] = card --

		card.LayoutOrder = 1 -- Ghim lên đầu
		local npcBaseData = NPCDataUtil.GetDataByIndexAndRarity(record.Index, record.Rarity)

		--Set attributes cho thẻ
		CardUtil.SetAttribute("Power", npcBaseData.Power, card)
		CardUtil.SetAttribute("Cooldown", npcBaseData.Cooldown, card)
		CardUtil.SetAttribute("Rarity", npcBaseData.Rarity, card)
		CardUtil.SetAttribute("IsEquipped", true, card)
		CardUtil.SetAttribute("DisplayName", npcBaseData.Model, card)

		local nameLabel = card:FindFirstChild("EmployeeName")
		if nameLabel then
			nameLabel.Text = npcBaseData.Model or "??"
		end
		if card:FindFirstChild("ItemImage") then
			card.ItemImage.Image = npcBaseData.Image
		end
		if card:FindFirstChild("Equipped") then
			card.Equipped.Visible = true
		end
		if card:FindFirstChild("Quantity") then
			card.Quantity.Visible = false
		end

		if card:FindFirstChild("Background") then
			local bgID = card.Background:GetAttribute(record.Rarity)
			if bgID then
				card.Background.Image = bgID
			end
		end
	end

	-- 2. Thẻ Rảnh Rỗi (Unequipped) - Gộp nhóm
	for groupKey, data in pairs(unequippedGroups) do
		local card = employeesHolder:FindFirstChild(groupKey)
		if not card then
			card = npcCardTemplate:Clone()
			card.Name = groupKey
			card.Visible = true
			card.Parent = employeesHolder
			card.MouseButton1Click:Connect(function()
				-- Tìm 1 UUID bất kỳ đang rảnh rỗi thuộc nhóm này
				local targetUUID = nil
				for u, r in pairs(ClientNPCStore.Records) do
					if not r.isEquipped and (tostring(r.Index) .. "_" .. tostring(r.Rarity)) == groupKey then
						targetUUID = u
						break
					end
				end
				if targetUUID then
					OnItemSelected(targetUUID, "NPC")
				end
			end)
		end

		activeCards[groupKey] = card

		card.LayoutOrder = 100 -- Xếp phía sau
		local npcBaseData = NPCDataUtil.GetDataByIndexAndRarity(data.Index, data.Rarity)
		--Set attributes cho thẻ
		CardUtil.SetAttribute("Power", npcBaseData.Power, card)
		CardUtil.SetAttribute("Cooldown", npcBaseData.Cooldown, card)
		CardUtil.SetAttribute("Rarity", npcBaseData.Rarity, card)
		CardUtil.SetAttribute("IsEquipped", false, card)
		CardUtil.SetAttribute("DisplayName", npcBaseData.Model, card)

		local nameLabel = card:FindFirstChild("EmployeeName")
		if nameLabel then
			nameLabel.Text = npcBaseData.Model or "??"
		end
		if card:FindFirstChild("ItemImage") then
			card.ItemImage.Image = npcBaseData.Image
		end
		if card:FindFirstChild("Equipped") then
			card.Equipped.Visible = false
		end

		local quantityLabel = card:FindFirstChild("Quantity")
		if quantityLabel then
			quantityLabel.Visible = true
			quantityLabel.Text = "x" .. tostring(data.Count)
		end

		if card:FindFirstChild("Background") then
			local bgID = card.Background:GetAttribute(data.Rarity)
			if bgID then
				card.Background.Image = bgID
			end
		end
	end

	-- 3. Dọn dẹp thẻ cũ
	for _, child in ipairs(employeesHolder:GetChildren()) do
		if child:IsA("GuiButton") and child.Name ~= "NPCCardTemplate" then
			if not activeCards[child.Name] then
				child:Destroy()
			end
		end
	end

	-- 4. Sắp xếp lại danh sách thẻ trong kho theo tiêu chí hiện tại
	InventorySortUtil.Sort(employeesHolder)
	InventorySortUtil.ApplySearch(employeesHolder)
end
--ReplaceService TODO: chuyen handle prompt nay ve dung vi tri cua nos
ProximityPromptService.PromptTriggered:Connect(function(triggeredPrompt: ProximityPrompt, playerTriggered: Player)
	if playerTriggered ~= player then
		return
	end

	if triggeredPrompt.Name == "ReplacePrompt" then
		local setupModel = triggeredPrompt.Parent

		-- Kiểm tra xem bàn này có thuộc Base của mình không
		local baseModel = setupModel.Parent.Parent
		if baseModel and baseModel:GetAttribute("Owner") ~= player.UserId then
			return -- Không cho phép tương tác với Base người khác
		end

		local slotNumber = setupModel:GetAttribute("SlotNumber")
		local oldSetupName = setupModel:GetAttribute("SetupName")
		--Lay them npc tai slot roi cho vao trong replacedTarget
		if slotNumber and oldSetupName then
			InventoryController.ReplacedTarget = {
				SlotNumber = slotNumber,
			}
		end

		inventoryUI.Main.Enabled = true
		inventoryUI.Main.HolderFrame.Visible = true
		inventoryUI.Main.btn_open.Visible = false
	end
end)

RS.Remotes.Inventory.GetInventory.OnClientEvent:Connect(function(action: string, ...)
	if action == "LoadAll" then
		--First called when join the game, called in DataInit
		local ownedSetups, ownedNPCs = ...
		if ownedSetups then
			for setupIndex, quantity in pairs(ownedSetups) do
				if setupIndex then
					InventoryController.AddsetupCard(setupIndex, quantity)
				end
			end
		end
	elseif action == "UpdateSetup" then
		local setupIndex, newQuantity = ...
		InventoryController.AddsetupCard(setupIndex, newQuantity)
	end
end)

--Receive event from server if the player has upgraded succesfully, only the uuid and the level got back

--Observers
local function OnRecordsChanged()
	SyncNPCCards()

	-- Update detail frame if selected item still exists, or close it if deleted
	if currentSelectedItemType == "NPC" and currentSelectedItemIndex then
		-- In grouped mode, currentSelectedItemIndex could be a UUID (if selected from group or equipped)
		-- Let's check if the record still exists and is accessible
		local record = ClientNPCStore.GetRecord(currentSelectedItemIndex)
		if not record then
			SetUILayoutState(false, "NPC")
			currentSelectedItemIndex = nil
			currentSelectedItemType = nil
			npcDetailFrame:SetAttribute("ActiveUUID", "")
		else
			CreateDetailPanel(currentSelectedItemIndex, "NPC")
		end
	end
end

ClientNPCStore.RecordAdded.Event:Connect(OnRecordsChanged)
ClientNPCStore.RecordUpdated.Event:Connect(OnRecordsChanged)
ClientNPCStore.RecordRemoved.Event:Connect(OnRecordsChanged)

--PlaceButton: Connect MỘT LẦN DUY NHẤT ở top-level, đọc currentSelectedItemIndex khi click
local function HandlePlaceButtonClicked()
	local target = InventoryController.ReplacedTarget
	if not target or not currentSelectedItemIndex or not currentSelectedItemType then
		return
	end

	if currentSelectedItemType == "Setup" then
		RS.Remotes.Inventory.ReplaceSetup:FireServer(target.SlotNumber, currentSelectedItemIndex)
	elseif currentSelectedItemType == "NPC" then
		RS.Remotes.Inventory.ReplaceEmployee:FireServer(target.SlotNumber, currentSelectedItemIndex)
	end

	--Close inventory sau khi place
	inventoryUI.Main.btn_open.Visible = true
	inventoryUI.Main.HolderFrame.Visible = false
	InventoryController.ReplacedTarget = nil
	SetUILayoutState(false, nil)
	currentSelectedItemIndex = nil
	currentSelectedItemType = nil
end

setupDetailFrame.PlaceButton.MouseButton1Click:Connect(HandlePlaceButtonClicked)
npcDetailFrame.PlaceButton.MouseButton1Click:Connect(HandlePlaceButtonClicked)

task.spawn(function()
	-- Khởi tạo trạng thái ban đầu: Hiện nút open, ẩn bảng Inventory
	inventoryUI.Main.Enabled = true
	inventoryUI.Main.HolderFrame.Visible = false
	inventoryUI.Main.btn_open.Visible = true

	InventoryController.OpenInventory()
	InventoryController.CloseInventory()
	HandleTabButtonSelected()
	local searchInput = mainInventory.SearchBox.Input
	local function GetActiveContainer(): GuiObject
		return if employeesHolder.Visible then employeesHolder else setupsHolder
	end

	InventorySortUtil.Init(mainInventory.CategoryButton, mainInventory.SortOrder, searchInput, GetActiveContainer)
	InventorySortUtil.SetCurrentTab("Setups", setupsHolder)

	-- Ẩn ProximityPrompt ở Base của người khác
	local function UpdatePromptVisibility(prompt: ProximityPrompt)
		local baseModel = prompt:FindFirstAncestor("Base1") -- Tên base có thể là Base1, Base2, vv
		if not baseModel then
			-- Thử tìm ancestor là con trực tiếp của workspace.Base
			local current = prompt
			while current and current.Parent ~= workspace.Base do
				current = current.Parent
			end
			baseModel = current
		end

		if baseModel and baseModel:IsA("Model") then
			local ownerId = baseModel:GetAttribute("Owner")
			if ownerId == player.UserId then
				prompt.Enabled = true
			else
				prompt.Enabled = false
			end
		end
	end

	-- Lắng nghe khi có Prompt mới xuất hiện trên Map
	workspace.Base.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("ProximityPrompt") then
			-- Chờ một chút để chắc chắn Parent đã được gán đầy đủ
			task.defer(function()
				UpdatePromptVisibility(descendant)
			end)
		end
	end)

	-- Lắng nghe khi Base đổi chủ
	for _, baseModel in workspace.Base:GetChildren() do
		if baseModel:IsA("Model") then
			baseModel:GetAttributeChangedSignal("Owner"):Connect(function()
				for _, descendant in baseModel:GetDescendants() do
					if descendant:IsA("ProximityPrompt") then
						UpdatePromptVisibility(descendant)
					end
				end
			end)
		end
	end

	-- Quét lần đầu khi vào game
	for _, descendant in workspace.Base:GetDescendants() do
		if descendant:IsA("ProximityPrompt") then
			UpdatePromptVisibility(descendant)
		end
	end
end)

return InventoryController
