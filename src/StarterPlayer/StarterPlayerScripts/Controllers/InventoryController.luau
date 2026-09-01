--Services
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local StarterPlayer = game:GetService("StarterPlayer")

--Utils
local npcDataUtil = require(RS.Shared.Utils.NPCUtils)
local ClientNPCStore = require(StarterPlayer.StarterPlayerScripts.Controllers.ClientNPCStore)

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

-- Ánh xạ UUID -> Card UI (để xóa card khi NPC bị xóa khỏi kho)
local uuidToCardMap: { [string]: GuiObject } = {}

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
		npcDetailFrame.Level.Text = "Level " .. tostring(npcRecord.Level)
		npcDetailFrame.ImageFrame.ItemImage.Image = npcBaseData.Image
		npcDetailFrame.ItemName.Text = npcBaseData.Model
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
	else
		local newItem = templateItem:Clone() --This new item is a text button--
		newItem.Name = itemIndex
		newItem.Parent = setupsHolder
		newItem.Visible = true

		local quantityLabel = newItem:FindFirstChild("Quantity")
		local itemName = newItem:FindFirstChild("Name")
		local itemImage = newItem:FindFirstChild("ItemImage")

		if quantityLabel and itemImage then
			quantityLabel.Text = "x" .. quantity
			itemImage.Image = setupData[itemIndex].Image
			itemName.Text = setupData[itemIndex].Name
		end

		newItem.MouseButton1Click:Connect(function()
			OnItemSelected(itemIndex, "Setup")
		end)
	end
end

-- Thêm thẻ NPC mới vào EmployeesHolder khi mua NPC thành công
local function AddNPCCard(npcUUID: string, npcRecord)
	local npcIndex = npcRecord.Index --Gio thanh so nguyen nen ko co tac dung may
	local npcRarity = npcRecord.Rarity
	local npcBaseData = NPCDataUtil.GetDataByIndexAndRarity(npcIndex, npcRarity)

	-- Tránh duplicate card
	if uuidToCardMap[npcUUID] then
		return
	end

	if not npcCardTemplate then
		warn("NPCCardTemplate không tìm thấy trong EmployeesHolder!")
		return
	end

	local newCard = npcCardTemplate:Clone()
	newCard.Name = npcUUID --Name of the model
	newCard.Visible = true

	-- Điền thông tin NPC vào thẻ (Tuỳ chỉnh theo tên Label trong Template của bạn)
	local nameLabel = newCard:FindFirstChild("Name")
	local npcImage = newCard:FindFirstChild("ItemImage")
	local backgroundImage = newCard:FindFirstChild("Background")
	local levelLabel = newCard:FindFirstChild("Level")
	-- local powerLabel = newCard:FindFirstChild("PowerLabel")
	-- local rarityLabel = newCard:FindFirstChild("RarityLabel")

	if npcRecord.isEquipped == true then
		newCard:FindFirstChild("Equipped").Visible = true
	end

	if levelLabel then
		levelLabel.Text = "Lv." .. tostring(npcRecord.Level)
	end

	if nameLabel then
		nameLabel.Text = npcBaseData.Model or "??;"
	end

	if npcImage then
		npcImage.Image = npcBaseData.Image
	end

	if backgroundImage then
		local rarityBackgroundID = backgroundImage:GetAttribute(npcRarity)
		if rarityBackgroundID then
			backgroundImage.Image = rarityBackgroundID
		end
	end
	-- if levelLabel then levelLabel.Text = "Lv." .. (npcRecord.Level or 1) end
	-- if powerLabel then powerLabel.Text = "Power: " .. (npcRecord.Power or 0) end
	-- if rarityLabel then rarityLabel.Text = npcRecord.Rarity or "Common" end

	newCard.Parent = employeesHolder

	-- Lưu vào map để có thể xóa sau này
	uuidToCardMap[npcUUID] = newCard

	newCard.MouseButton1Click:Connect(function()
		OnItemSelected(npcUUID, "NPC")
	end)
end

local function UpdateNPCCard(employeeUUID: string)
	--This one be called to take values from the ClientNPCStore and update the card
	local employeeRecord = ClientNPCStore.GetRecord(employeeUUID)
	if not employeeRecord then
		return
	end

	--Thong tin tren card gom co hinh anh, equippedText va level, nhung hinh anh hien tai thi la gia tri fixed
	local employeeCard = employeesHolder:FindFirstChild(employeeUUID)
	if not employeeCard then
		warn("Employee card is not found of " .. employeeUUID)
		return
	end

	local isEmployeeEquipped = employeeRecord.isEquipped
	local employeeLevel = employeeRecord.Level

	if isEmployeeEquipped == true then
		employeeCard.Equipped.Visible = true
	else
		employeeCard.Equipped.Visible = false
	end
	employeeCard.Level.Text = "Lv." .. tostring(employeeLevel)
end

-- Xóa thẻ NPC khỏi EmployeesHolder khi NPC bị bán/xóa
local function RemoveNPCCard(npcUUID: string)
	local card = uuidToCardMap[npcUUID]
	if card then
		card:Destroy()
		uuidToCardMap[npcUUID] = nil
	end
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
ClientNPCStore.RecordAdded.Event:Connect(function(npcUUID, npcRecord)
	AddNPCCard(npcUUID, npcRecord)
end)
ClientNPCStore.RecordUpdated.Event:Connect(function(npcUUID, npcRecord)
	--Update detail frame
	if currentSelectedItemIndex == npcUUID then
		CreateDetailPanel(npcUUID, "NPC")
	end

	--Update employee card
	UpdateNPCCard(npcUUID)
end)
ClientNPCStore.RecordRemoved.Event:Connect(function(npcUUID)
	RemoveNPCCard(npcUUID)
	-- Nếu đang xem NPC bị xóa thì đóng detail panel
	if currentSelectedItemIndex == npcUUID then
		SetUILayoutState(false, "NPC")
		currentSelectedItemIndex = nil
		currentSelectedItemType = nil
		npcDetailFrame:SetAttribute("ActiveUUID", "")
	end
end)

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
