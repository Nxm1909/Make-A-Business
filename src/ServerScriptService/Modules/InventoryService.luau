--!strict
--SERVICES
local RS = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--Modules
local SetupDataModule = require(RS.Shared.Data.SetupData)
local DataManager = require(ServerScriptService.Data.DataManager)

--types
type SetupInfo = SetupDataModule.SetupInfo

local InventoryService = {}

--Add Setup to player inventory
function InventoryService.AddSetup(player: Player, setupIndex: string)
	DataManager.AddSetup(player, setupIndex, 1)

	local newQuantity = DataManager.GetSetupQuantity(player, setupIndex)
	RS.Remotes.Inventory.GetInventory:FireClient(player, "UpdateSetup", setupIndex, newQuantity)
end

function InventoryService.RemoveSetup(player: Player, setupIndex: string)
	DataManager.RemoveSetup(player, setupIndex, 1)

	local newQuantity = DataManager.GetSetupQuantity(player, setupIndex)
	RS.Remotes.Inventory.GetInventory:FireClient(player, "UpdateSetup", setupIndex, newQuantity)
end

function InventoryService.HasSetup(player: Player, setupIndex: string): boolean
	local quantity = DataManager.GetSetupQuantity(player, setupIndex)
	return quantity > 0
end

function InventoryService.SwapSetup(player: Player, oldSetup: string, newSetup: string)
	-- Trả lại bàn cũ
	InventoryService.AddSetup(player, oldSetup)
	-- Trừ bàn mới
	InventoryService.RemoveSetup(player, newSetup)
end

return InventoryService
