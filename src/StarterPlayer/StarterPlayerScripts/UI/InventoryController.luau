--Services
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

--Objects data
local setupData = require(RS.Shared.Data.SetupData)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local inventoryUI = playerGui:WaitForChild("Inventory")
local holderFrame = inventoryUI.Main:WaitForChild("HolderFrame")
local containerFrame = holderFrame:WaitForChild("ContainerFrame")
local itemHolder = containerFrame.ItemHolder
local templateItem = itemHolder:FindFirstChild("ItemTemplate")

--UTILS--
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

function InventoryController.CloseInventory()
	local openButton = inventoryUI.Main:WaitForChild("btn_open")
	local holderFrame = inventoryUI.Main.HolderFrame
	local closeButton = containerFrame.CloseButton

	closeButton.MouseButton1Click:Connect(function()
		holderFrame.Visible = false
		openButton.Visible = true
	end)
end

function InventoryController.HandleTabButtonSelected()
	local setupsTabButton = containerFrame.SetupsButton
	local employeesButton = containerFrame.EmployeesButton

	--SET SETUPS BUTTON AS DEFAULT--
	changeTabButtonUI(setupsTabButton, true)

	setupsTabButton.Activated:Connect(function()
		changeTabButtonUI(setupsTabButton, true)
		--turn off employee tab button--
		changeTabButtonUI(employeesButton, false)
	end)

	employeesButton.Activated:Connect(function()
		changeTabButtonUI(employeesButton, true)
		--turn off setups tab button--
		changeTabButtonUI(setupsTabButton, false)
	end)
end

function InventoryController.UpdateItemUI(itemIndex: string, quantity: number) --Index trong setupData
	local existingItem = itemHolder:FindFirstChild(itemIndex)

	-- Nếu quantity <= 0, xóa item khỏi UI
	if quantity <= 0 then
		if existingItem then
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
		newItem.Parent = itemHolder
		newItem.Visible = true

		local quantityLabel = newItem:FindFirstChild("Quantity")
		local itemImage = newItem:FindFirstChild("ItemImage")

		if quantityLabel and itemImage then
			quantityLabel.Text = "x" .. quantity
			itemImage.Image = setupData[itemIndex].Image
		end

		newItem.MouseButton1Click:Connect(function()
			local target = InventoryController.ReplacedTarget
			if target ~= nil then
				RS.Remotes.Inventory.ReplaceSetup:FireServer(target.SlotNumber, target.OldSetupName, itemIndex)
				--Close inventory
				local openButton = inventoryUI.Main.btn_open
				local holderFrame = inventoryUI.Main.HolderFrame

				openButton.Visible = true
				holderFrame.Visible = false

				InventoryController.ReplacedTarget = nil
			end
		end)
	end
end

ProximityPromptService.PromptTriggered:Connect(function(triggeredPrompt: ProximityPrompt, playerTriggered: Player)
	if triggeredPrompt.Name == "ReplacePrompt" then
		local setupModel = triggeredPrompt.Parent

		local slotNumber = setupModel:GetAttribute("SlotNumber")
		local oldSetupName = setupModel:GetAttribute("SetupName")

		if slotNumber and oldSetupName then
			InventoryController.ReplacedTarget = {
				SlotNumber = slotNumber,
				OldSetupName = oldSetupName,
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
		local ownedSetups = ...
		for setupIndex, quantity in pairs(ownedSetups) do
			if setupIndex then
				InventoryController.UpdateItemUI(setupIndex, quantity)
			end
		end
	elseif action == "UpdateSetup" then
		local setupIndex, newQuantity = ...
		InventoryController.UpdateItemUI(setupIndex, newQuantity)
	end
end)

task.spawn(function()
	-- Khởi tạo trạng thái ban đầu: Hiện nút open, ẩn bảng Inventory
	inventoryUI.Main.Enabled = true
	inventoryUI.Main.HolderFrame.Visible = false
	inventoryUI.Main.btn_open.Visible = true

	InventoryController.OpenInventory()
	InventoryController.CloseInventory()
	InventoryController.HandleTabButtonSelected()
end)

return InventoryController
