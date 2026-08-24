--Services
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

--Datad
local SetupData = require(RS.Shared:WaitForChild("Data").SetupData)

local ShopController = {}

local ShopsFolder = workspace:WaitForChild("Shops", 5)
local SetupPrompt = ShopsFolder:WaitForChild("SetupShop").ShopPrompt

local SetupFrame = player.PlayerGui:WaitForChild("Shops", 2).Setup.Frame
local closeButton = SetupFrame.CloseButton
local ItemHolder = SetupFrame.ItemHolder
local ItemTemplate = ItemHolder.Template

function ShopController.PrepareSetupUI(player: Player)
	for index, item in SetupData do
		local newItem = ItemTemplate:Clone()
		newItem.Name = index
		newItem.txt_title.Text = item.Name
		newItem.img_item.Image = item.Image
		newItem.txt_price.Text = item.Price
		newItem.Visible = true
		newItem.LayoutOrder = item.Order
		newItem.Parent = ItemHolder
	end
end

function ShopController.HandleBuy()
	for _, itemFrame in ItemHolder:GetChildren() do
		if itemFrame:IsA("Frame") then
			local buyButton = itemFrame.btn_buy
			buyButton.MouseButton1Click:Connect(function()
				local itemName = itemFrame.Name
				local itemData = SetupData[itemName]
				if itemData then
					RS.Remotes.Shops.BuySetup:FireServer(itemName)
				end
			end)
		end
	end
end

SetupPrompt.Triggered:Connect(function(player)
	SetupFrame.Visible = true
end)

closeButton.MouseButton1Click:Connect(function()
	SetupFrame.Visible = false
end)

task.spawn(function()
	ShopController.PrepareSetupUI(player)
	ShopController.HandleBuy()
end)

return ShopController