--!strict

--SERVICES
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--MODULES
local DataManager = require(ServerScriptService.Data.DataManager)
local TableSpawner = require(ServerScriptService.Modules.TableSpawner)

--Objects Data
local SetupData = require(RS.Shared.Data.SetupData)

local BasesFolder = workspace.Base

type BaseData = { [number]: Model }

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
	if slotsOwned <= 0 then
		return
	end --return if player has no table

	local slotsData = playerData.Slots

	print(playerData)

	--spawn tables
	local slotHolder = playerBase:FindFirstChild("Slots")

	for i = 1, slotsOwned do
		local setupToSpawn = slotsData[i]
		local setupName = SetupData[setupToSpawn.Setup].Name
		local setupModel = ServerStorage.Models.Setups:FindFirstChild(setupName)
		if not setupModel then
			warn("Cant find the template model")
			return
		end

		local clonedSetup = setupModel:Clone()

		for _, part in slotHolder:GetChildren() do
			if part:IsA("Part") and part:GetAttribute("Slot") then
				local slotOrder = part:GetAttribute("Slot")
				if tonumber(slotOrder) == i then
					TableSpawner.SpawnTable(part, clonedSetup, playerBase, false)
					part:SetAttribute("IsOccupied", true)
				end
			end
		end
	end
end

function Base.ReplaceSetupAtSlot(player: Player, slotNum: number, newSetupName: string)
	local playerBase = Base.Bases[player.UserId]
	if not playerBase then
		warn("Cant find player's Base")
		return
	end

	local newSetupModel = ServerStorage.Models.Setups:FindFirstChild(newSetupName):Clone()
	if not newSetupModel then
		warn("Cant't find the Setup model")
		return
	end

	--Delete current setup
	local setupFolder = playerBase.Tables
	local slotFolder = playerBase.Slots
	for _, setupModel in setupFolder:GetChildren() do
		if setupModel:GetAttribute("SlotNumber") == slotNum then
			setupModel:Destroy()

			--Spawn the new setup
			local spawnLocation = slotFolder:FindFirstChild(tostring(slotNum))
			if not spawnLocation then
				warn("Sum thing won with spawn location")
				return
			end

			TableSpawner.SpawnTable(spawnLocation, newSetupModel, playerBase, false)
		end
	end
end

Players.PlayerAdded:Connect(Base.AddPlayer)
Players.PlayerRemoving:Connect(Base.RemovePlayer)

return Base
