--!strict
--SERVICES
local RS = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

--DATA--
local NPCDataUtil = require(RS.Shared.Utils.NPCUtils)

--Modules
local SetupDataModule = require(RS.Shared.Data.SetupData)
local DataManager = require(ServerScriptService.Services.DataService.DataManager)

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

function InventoryService.AddNPC(player: Player, npcIndex: string, npcRarity: string)
	local npcUUID = HttpService:GenerateGUID(false)

	local npcData = NPCDataUtil.GetDataByIndexAndRarity(npcIndex, npcRarity)
	if not npcData then
		warn("Can't get npc data")
		return
	end

	local npcBaseRecord = {
		UUID = npcUUID,
		Index = npcIndex,
		Rarity = npcRarity,
		Level = 1,
		Power = npcData.Power,
		Cooldown = npcData.Cooldown,
		EquippedSlot = nil,
		isEquipped = false,
	}

	--DataManager.SaveRecord
	DataManager.AddNPCRecord(player, npcUUID, npcBaseRecord)
	--FireEvent to client updateNPC
	RS.Remotes.Inventory.GetInventory:FireClient(player, "AddNPC", npcUUID, npcBaseRecord)
end

function InventoryService.RemoveNPC(player: Player, npcUUID: string)
	--DataManager.RemoveNPCRecord
	DataManager.RemoveNPCRecord(player, npcUUID)
	--FireClient to update
	RS.Remotes.Inventory.GetInventory:FireClient(player, "RemoveNPC", npcUUID)
end

--Kiem tra xem player co so huu npc mang ma uuid nay khong
function InventoryService.HasNPC(player: Player, npcUUID): boolean?
	--DataManager.GetNPCRecord()
	local record = DataManager.GetNPCRecord(player, npcUUID)
	if not record then
		return false
	end

	return true
end

function InventoryService.SwapNPC(player: Player, oldUUID: string, newUUID: string, slotNumber: number)
	local oldRecord = nil

	if oldUUID then
		oldRecord = DataManager.GetNPCRecord(player, oldUUID)
		if oldRecord then
			oldRecord.EquippedSlot = nil
			oldRecord.isEquipped = false
		end
		DataManager.UpdateNPCRecord(player, oldUUID, oldRecord)
	end

	--Gan npc vao trong slot moi
	local newRecord = DataManager.GetNPCRecord(player, newUUID)
	if newRecord then
		newRecord.EquippedSlot = slotNumber
		newRecord.isEquipped = true
	end
	DataManager.UpdateNPCRecord(player, newUUID, newRecord)

	--Fire event de cap nhat trong inventory
	RS.Remotes.Inventory.GetInventory:FireClient(player, "SwapNPC", oldUUID, newUUID, slotNumber)
end
return InventoryService
