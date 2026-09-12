--!strict

--SERVICES
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CollectionService = game:GetService("CollectionService")

--MODULES
local DataManager = require(ServerScriptService.Services.DataService.DataManager)
local TableSpawner = require(ServerScriptService.Utils.TableSpawner)
local MoneyPadManager = require(ServerScriptService.Services.EconomyService.MoneyPadManager)
local PoolManager = require(RS.Shared.Utils.PoolManager)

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
-- Bảng lưu trữ NPC Object đang làm việc tại bàn để dễ dàng thu hồi về Pool
Base.EmployeeObjects = {}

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
		-- Thu hồi nhân viên về Pool
		if Base.EmployeeObjects[player.UserId] then
			for slotNum, npcObj in pairs(Base.EmployeeObjects[player.UserId]) do
				PoolManager.Release(npcObj.Model.Name, npcObj)
			end
			Base.EmployeeObjects[player.UserId] = nil
		end

		-- Dọn dẹp bàn ghế
		if playerBase:FindFirstChild("Tables") then
			for _, setup in playerBase.Tables:GetChildren() do
				setup:Destroy()
			end
		end

		-- Reset trạng thái các Slot
		if playerBase:FindFirstChild("Slots") then
			for _, slot in playerBase.Slots:GetChildren() do
				if slot:IsA("BasePart") then
					slot:SetAttribute("IsOccupied", false)
				end
			end
		end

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

	local NPCPivot = setupModel:FindFirstChild("NPCPivot")
	if not NPCPivot then
		return
	end

	local employeeBaseData = npcDataUtil.GetDataByIndexAndRarity(employeeRecord.Index, employeeRecord.Rarity)

	-- Dùng PoolManager thay vì Clone()
	local npcObject = PoolManager.Get(employeeBaseData.Model, NPCPivot)
	local employeeModel = npcObject.Model

	employeeModel:SetAttribute("Cooldown", employeeBaseData.Cooldown) --Cooldown attribute dùng để visualbar
	employeeModel:SetAttribute("Slot", slotNum)
	CollectionService:AddTag(employeeModel, "ActiveEmployee") --Sử dụng collectionService để bắt đầu visualbar

	-- Xóa bỏ ProximityPrompt HireNPC (bị dính từ lúc rút ra khỏi Pool)
	local targetPart = employeeModel:FindFirstChild("HumanoidRootPart") or employeeModel
	local prox = targetPart:FindFirstChild("HireNPC")
	if prox then
		prox:Destroy()
	end

	-- Set PrimaryPart / Pivot
	local primaryPart = employeeModel:FindFirstChild("HumanoidRootPart") or employeeModel:FindFirstChild("Torso")
	if primaryPart then
		employeeModel.PrimaryPart = primaryPart
	end

	-- Giữ chân nhân viên tại bàn (để không bị rớt xuyên map nếu NPCPivot không có CanCollide)
	local hrp = employeeModel:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.Anchored = true
	end

	employeeModel.Parent = NPCPivot
	employeeModel:PivotTo(NPCPivot.CFrame)

	-- Lưu lại npcObject để thu hồi sau này
	if not Base.EmployeeObjects[player.UserId] then
		Base.EmployeeObjects[player.UserId] = {}
	end
	Base.EmployeeObjects[player.UserId][slotNum] = npcObject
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
			-- Thu hồi NPC cũ đang đứng ở bàn này về Pool TRƯỚC KHI xóa setup
			if Base.EmployeeObjects[player.UserId] and Base.EmployeeObjects[player.UserId][slotNum] then
				local oldNpcObj = Base.EmployeeObjects[player.UserId][slotNum]
				PoolManager.Release(oldNpcObj.Model.Name, oldNpcObj)
				Base.EmployeeObjects[player.UserId][slotNum] = nil
			end

			setupModel:Destroy()

			--Spawn the new setup
			local spawnLocation = slotFolder:FindFirstChild(tostring(slotNum))
			if not spawnLocation then
				warn("Sum thing won with spawn location")
				return
			end

			TableSpawner.SpawnTable(spawnLocation, newSetupModel, playerBase)
		end
	end
end

function Base.ReplaceEmployeeAtSlot(player: Player, slotNum: number, npcBaseData)
	local npcModelName = npcBaseData.Model
	if not npcModelName then
		return
	end

	local playerBase = Base.Bases[player.UserId]
	if not playerBase then
		warn("Cant find player's Base")
		return
	end

	-- Lấy NPC mới từ Pool thay vì Clone
	local spawnLocation = nil
	local setupFolder = playerBase.Tables
	for _, setupModel in setupFolder:GetChildren() do
		if setupModel:GetAttribute("SlotNumber") == slotNum then
			spawnLocation = setupModel:FindFirstChild("NPCPivot")
			break
		end
	end

	if not spawnLocation then
		return
	end

	-- Thu hồi NPC cũ đang đứng ở bàn này về Pool
	if Base.EmployeeObjects[player.UserId] and Base.EmployeeObjects[player.UserId][slotNum] then
		local oldNpcObj = Base.EmployeeObjects[player.UserId][slotNum]
		PoolManager.Release(oldNpcObj.Model.Name, oldNpcObj)
		Base.EmployeeObjects[player.UserId][slotNum] = nil
	end

	local npcObject = PoolManager.Get(npcModelName, spawnLocation)
	local npcModel = npcObject.Model

	npcModel:SetAttribute("Cooldown", npcBaseData.Cooldown) --Attribute cooldown dùng để tính visual bar
	npcModel:SetAttribute("Slot", slotNum)
	CollectionService:AddTag(npcModel, "ActiveEmployee") --Start visual bar bằng InstanceAddedSignal

	-- Xóa bỏ ProximityPrompt HireNPC (bị dính từ lúc rút ra khỏi Pool)
	local targetPart = npcModel:FindFirstChild("HumanoidRootPart") or npcModel
	local prox = targetPart:FindFirstChild("HireNPC")
	if prox then
		prox:Destroy()
	end

	-- Set PrimaryPart / Pivot
	local primaryPart = npcModel:FindFirstChild("HumanoidRootPart") or npcModel:FindFirstChild("Torso")
	if primaryPart then
		npcModel.PrimaryPart = primaryPart
	end

	-- Giữ chân nhân viên tại bàn (để không bị rớt xuyên map)
	local hrp = npcModel:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.Anchored = true
	end

	npcModel.Parent = spawnLocation
	npcModel:PivotTo(spawnLocation.CFrame)

	-- Lưu lại NPC mới
	if not Base.EmployeeObjects[player.UserId] then
		Base.EmployeeObjects[player.UserId] = {}
	end
	Base.EmployeeObjects[player.UserId][slotNum] = npcObject
end

Players.PlayerAdded:Connect(Base.AddPlayer)
Players.PlayerRemoving:Connect(Base.RemovePlayer)

return Base
