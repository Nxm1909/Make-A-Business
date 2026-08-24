--SERVICES
local RS = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local InventoryService = require(ServerScriptService.Services.PlayerService.InventoryService)

--DATA
local DataManager = require(ServerScriptService.Services.DataService.DataManager)
local SetupData = require(RS.Shared.Data.SetupData)

local SetupShop = {}

function SetupShop.BuySetup(player: Player, itemIndex: string)
	local itemData = SetupData[itemIndex]
	local setupModel = RS.Components.Objects.Tables:FindFirstChild(itemData.Name)
	
	if not itemData then
		warn("Item not found")
		return
	end
	
	local playerData = DataManager.GetData(player)
	if not playerData then
		warn("Player data not found")
		return
	end
	
	local cash = playerData.Cash
	local price = itemData.Price
	if cash < price then
		warn("Not enough cash")
		return
	end
	
	DataManager.SubtractCash(player, price)
	--Add item to playerInventory
	InventoryService.AddSetup(player, itemIndex)
end

RS.Remotes.Shops.BuySetup.OnServerEvent:Connect(SetupShop.BuySetup)

return SetupShop
