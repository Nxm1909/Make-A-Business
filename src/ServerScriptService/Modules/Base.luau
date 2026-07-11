--!strict

--SERVICES
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--MODULES
local DataManager = require(ServerScriptService.Data.DataManager)
local TableSpawner = require(ServerScriptService.Modules.TableSpawner)

local BasesFolder = workspace.Base

type BaseData = { [number]: Model}

local Base = {}

Base.Bases = {} :: BaseData

function Base.AddPlayer(player: Player) --Add player to base
	local BaseEvent = RS.Remotes.BaseEvent
	
	if Base.Bases[player.UserId] then
		return
	end
	
	for _, child in BasesFolder:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("Owner") ~= nil then
			if child:GetAttribute("Owner") == "" then
				child:SetAttribute("Owner", player.UserId)
				Base.Bases[player.UserId] = child
				BaseEvent:FireClient(player, "Claimed", child)
				return
			end
		end
	end
end

function Base.RemovePlayer(player: Player)
	local playerBase = Base.Bases[player.UserId]
	if playerBase then
		playerBase:SetAttribute("Owner", nil)
		Base.Bases[player.UserId] = nil
	end
end

function Base.GetBaseFromPlayer(player: Player)
	return Base.Bases[player.UserId]
end

function Base.LoadExistedTables(player: Player) --This get called in DataInit
	local playerBase = Base.Bases[player.UserId]
	if not playerBase then
		warn("Can't find player base in the array")
		return
	end
	
	--get tables data
	local playerData = DataManager.GetData(player)
	if not playerData then
		warn("Can't find player data")
		return
	end
	local slotsOwned = playerData.SlotsOwned
	if slotsOwned <= 0 then return end --return if player has no table
	
	--spawn tables
	local tablesHolder = playerBase:FindFirstChild("Tables")
	local slotHolder = playerBase:FindFirstChild("Slots")
	local templateTable = RS.Components.Objects.Tables.BasicTable --sau nay thay bang array table trong data
	
	for i = 1, slotsOwned do
		local clonedTable = templateTable:Clone()
		for _, part in slotHolder:GetChildren() do
			if part:IsA("Part") and part:GetAttribute("Slot") then
				local slotOrder = part:GetAttribute("Slot")
				if tonumber(slotOrder) == i then
					TableSpawner.SpawnTable(part, clonedTable, playerBase, false)
					part:SetAttribute("IsOccupied", true)
				end
				
			end
		end
	end
end

Players.PlayerAdded:Connect(Base.AddPlayer)
Players.PlayerRemoving:Connect(Base.RemovePlayer)

return Base