--!strict

--SERVICES
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--MODULES
local DataManager = require(ServerScriptService.Data.DataManager)
local TableSpawner = require(ServerScriptService.Modules.TableSpawner)
local MoneyPadManager = require(ServerScriptService.Modules.Manager.MoneyPadManager)

--Objects Data
local SetupData = require(RS.Shared.Data.SetupData)

--Utils
local npcDataUtil = require(RS.Shared.Utils.NPCUtils)

--MODELS--
local floorModels = ServerStorage.Models.Floors

local FLOOR_HEIGHT = 16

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

				-- Gọi hàm detect pad ngay sau khi nhận Base (thêm đối số child)
				MoneyPadManager.DetectMoneyPadTouched(player, child)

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

local function LoadExistedEmployeeAtSetup(player: Player, slotNum: number, setupModel: Model)
	local playerData = DataManager.GetData(player)
	-- Xử lý key số hoặc chữ từ DataStore
	local slotData = playerData.Slots[tostring(slotNum)] or playerData.Slots[slotNum]

	if not slotData then
		return
	end

	local employeeUUID = slotData.Employee
	if not employeeUUID or employeeUUID == "" then
		return
	end

	local employeeRecord = DataManager.GetNPCRecord(player, employeeUUID)
	if not employeeRecord then
		warn("Can't get employeeRecord")
		return
	end
	local employeeBaseData = npcDataUtil.GetDataByIndexAndRarity(employeeRecord.Index, employeeRecord.Rarity)
	local employeeModel = ServerStorage.Models.NPC:FindFirstChild(employeeBaseData.Model):Clone()

	local NPCPivot = setupModel:FindFirstChild("NPCPivot")
	employeeModel.Parent = NPCPivot
	employeeModel:PivotTo(NPCPivot.CFrame)
end

function Base.LoadExistedFloors(player: Player) --Get called in data init
	local playerData = DataManager.GetData(player)
	if not playerData then
		return
	end

	local baseModel = Base.GetBaseFromPlayer(player)
	if not baseModel then
		return
	end
	local floorOwned = playerData.FloorOwned

	for i = 1, floorOwned do
		local previousFloor = baseModel:FindFirstChild("Floor_" .. tostring(i - 1))
		if not previousFloor then
			warn("Cant find previous floor " .. tostring(i - 1))
			return
		end
		local holeCover = previousFloor.Model:FindFirstChild("HoleCover")
		if holeCover then --Floor 0 khong co hole cover
			holeCover.Transparency = 1
			holeCover.CanCollide = false
		end

		local NextFloorModel = floorModels.FloorDefault:Clone()
		NextFloorModel.Name = "Floor_" .. tostring(i)
		NextFloorModel.Parent = baseModel
		NextFloorModel:PivotTo(previousFloor:GetPivot() * CFrame.new(0, FLOOR_HEIGHT, 0))

		--Chuyen slotpart tu trong model sang SlotsFolder
		local slotsModel = NextFloorModel.SlotsModel
		for _, part in slotsModel:GetChildren() do
			if part:IsA("BasePart") and part:GetAttribute("Slot") then
				local attributeValue = tonumber(part:GetAttribute("Slot"))
				local newValue = attributeValue + 8 * i
				part:SetAttribute("Slot", newValue)
				part.Name = tostring(newValue)
				part.Parent = baseModel.Slots
			end
		end
	end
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
		-- Xử lý key số hoặc chữ
		local setupToSpawn = slotsData[tostring(i)] or slotsData[i]
		if not setupToSpawn or not setupToSpawn.Setup then
			continue
		end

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
					local spawnedSetup = TableSpawner.SpawnTable(part, clonedSetup, playerBase, false)
					LoadExistedEmployeeAtSetup(player, i, spawnedSetup)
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

			TableSpawner.SpawnTable(spawnLocation, newSetupModel, playerBase, true)
		end
	end
end

function Base.ReplaceEmployeeAtSlot(player: Player, slotNum: number, npcModelName: string)
	local playerBase = Base.Bases[player.UserId]
	if not playerBase then
		warn("Cant find player's Base")
		return
	end

	local npcModel = ServerStorage.Models.NPC:FindFirstChild(npcModelName):Clone()
	if not npcModel then
		warn("Cant't find the NPC model")
		return
	end

	--Delete current employee
	local setupFolder = playerBase.Tables
	local slotFolder = playerBase.Slots
	for _, setupModel in setupFolder:GetChildren() do
		if setupModel:GetAttribute("SlotNumber") == slotNum then
			setupModel.NPCPivot:ClearAllChildren()

			--Spawn the new employee
			local spawnLocation = setupModel.NPCPivot
			if not spawnLocation then
				warn("Sum thing won with spawn location")
				return
			end

			--TODO: Hien tai thi chi set thang employee vao lam child cua npc pivot, tuong lai cai tien gi do cung duoc
			npcModel.Parent = spawnLocation
			npcModel:PivotTo(spawnLocation.CFrame)
		end
	end
end

Players.PlayerAdded:Connect(Base.AddPlayer)
Players.PlayerRemoving:Connect(Base.RemovePlayer)

return Base
