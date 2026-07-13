--Services
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

--Objects data
local setupData = require(RS.Shared.Data.SetupData)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local inventoryUI = playerGui:WaitForChild("Inventory")
local itemHolder = inventoryUI.Setups.Main:WaitForChild("Frame").ItemHolder
local templateItem = itemHolder:FindFirstChild("ItemTemplate")

local InventoryController = {}

InventoryController.ReplacedTarget = nil

function InventoryController.OpenInventory()
	local openButton = inventoryUI:WaitForChild("Setups").btn_open
	local mainScreen = inventoryUI:WaitForChild("Setups").Main

	openButton.MouseButton1Click:Connect(function()
		mainScreen.Enabled = true
		openButton.Visible = false
	end)
end

function InventoryController.CloseInventory()
	local openButton = inventoryUI:WaitForChild("Setups").btn_open
	local mainScreen = inventoryUI:WaitForChild("Setups").Main
	local closeButton = mainScreen.btn_close

	closeButton.MouseButton1Click:Connect(function()
		mainScreen.Enabled = false
		openButton.Visible = true
	end)
end

function InventoryController.UpdateItemUI(itemIndex: string, quantity: number) --Index trong setupData
	local existingItem = itemHolder:FindFirstChild(itemIndex)

	if existingItem then
		local quantityLabel = existingItem:FindFirstChild("txt_quantity")
		local itemImage = existingItem:FindFirstChild("img_item")

		if quantityLabel and itemImage then
			quantityLabel.Text = "x" .. quantity
		end
	else
		local newItem = templateItem:Clone()
		newItem.Name = itemIndex
		newItem.Parent = itemHolder
		newItem.Visible = true

		local quantityLabel = newItem:FindFirstChild("txt_quantity")
		local itemImage = newItem:FindFirstChild("img_item")

		if quantityLabel and itemImage then
			quantityLabel.Text = "x" .. quantity
			print(itemIndex)
			itemImage.Image = setupData[itemIndex].Image
		end

		itemImage.MouseButton1Click:Connect(function()
			local target = InventoryController.ReplacedTarget
			if target ~= nil then
				RS.Remotes.Inventory.ReplaceSetup:FireServer(target.SlotNumber, target.OldSetupName, itemIndex)
				--Close inventory
				local openButton = inventoryUI:WaitForChild("Setups").btn_open
				local mainScreen = inventoryUI:WaitForChild("Setups").Main

				openButton.Visible = true
				mainScreen.Enabled = false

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

		inventoryUI.Setups.Main.Enabled = true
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
	elseif action == "AddSetup" then
		local setupIndex, newQuantity = ...
		InventoryController.UpdateItemUI(setupIndex, newQuantity)
	end
end)

task.spawn(function()
	InventoryController.OpenInventory()
	InventoryController.CloseInventory()
end)

return InventoryController
