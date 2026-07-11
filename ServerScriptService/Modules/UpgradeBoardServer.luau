--!strict
local RS = game:GetService("ReplicatedStorage")
local ServerScriptServer = game:GetService("ServerScriptService")

--MODULES
local BaseModule = require(script.Parent.Base)
local DataManager = require(ServerScriptServer.Data.DataManager)
local TableSpawner = require(ServerScriptServer.Modules.TableSpawner)

--EVENTS
local Remotes = RS.Remotes

local UpgradeBoardServer = {}

local tableModels = RS.Components.Objects.Tables

function UpgradeBoardServer.HandleNewTable(player: Player, baseModel: Model)
	local actualBase = BaseModule.GetBaseFromPlayer(player)
	if actualBase ~= baseModel then
		warn("Player is not the owner of the base")
		return
	end
	
	local playerData = DataManager.GetData(player)
	if not playerData then 
		warn("Player data is not found")
		return
	end
	
	local slotsOwned = DataManager.GetData(player).SlotsOwned
	local nextTableSlot = slotsOwned + 1
	local targetSlotPart = nil
	
	for _, part in baseModel:GetDescendants() do
		if part:IsA("Part") and part:GetAttribute("Slot") then
			if part:GetAttribute("IsOccupied") then
				continue
			end
			
			if part:GetAttribute("Slot") == nextTableSlot or tonumber(part:GetAttribute("Slot")) == nextTableSlot  then
				part:SetAttribute("IsOccupied", true)
				targetSlotPart = part
				break
			end
		end
	end
	
	if not targetSlotPart then
		RS.Remotes.MaxUpgradeAlert:FireClient(player, "Max tables reached")
		return
	end
	
	--Spawn defaut table
	local cloneTable = tableModels.BasicTable:Clone()
	
	if cloneTable then
		TableSpawner.SpawnTable(targetSlotPart, cloneTable, baseModel)
		slotsOwned = slotsOwned + 1
		
		--Sync to Data
		DataManager.IncreaseSlots(player, 1)
	end
	
end

Remotes.UpgradeBoard.OnServerEvent:Connect(function(player: Player, upgradeType: string, baseModel: Model)
	if upgradeType == "Table upgrade" then
		UpgradeBoardServer.HandleNewTable(player, baseModel)
	end
end)


return UpgradeBoardServer