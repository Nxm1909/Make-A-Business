--Services
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

--Objects data
local setupData = require(RS.Shared.Data.SetupData)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local inventoryUI = playerGui:WaitForChild("Inventory")
local itemHolder = inventoryUI.Setups.Main:WaitForChild("Frame").ItemHolder
local templateItem = itemHolder:FindFirstChild("ItemTemplate")

local InventoryController = {}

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
	print(itemIndex)
	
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
			itemImage.Image = setupData[itemIndex].Image
		end
	end
end

RS.Remotes.Inventory.GetInventory.OnClientEvent:Connect(function(action: string, ...)
	if action == "LoadAll" then
		--First called when join the game, called in DataInit
		local ownedSetups = ...
		for setupIndex, quantity in pairs(ownedSetups) do
			InventoryController.UpdateItemUI(setupIndex, quantity)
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