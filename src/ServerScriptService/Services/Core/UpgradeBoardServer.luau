--!strict
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

--MODULES
local BaseModule = require(script.Parent.Base)
local DataManager = require(ServerScriptService.Services.DataService.DataManager)
local TableSpawner = require(ServerScriptService.Utils.TableSpawner)

local tableModels = ServerStorage.Models.Setups
local floorModels = ServerStorage.Models.Floors

local FLOOR_HEIGHT = 16
local MAX_FLOORS_UPGRADE = 10
local SETUP_UPGRADE_BASE_PIRCE = 100
local SETUP_PRICE_MULTIPLIER = 2
local FLOOR_UPGRADE_BASE_PRICE = 30000
local FLOOR_PRICE_MULTIPLIER = 50
local UPGRADE_INTERVAL_TIME = 0.5

local ALERT_TYPE = {
	WARNING = "Warning",
}

--EVENTS
local Remotes = RS.Remotes

local debounce = {}

local UpgradeBoardServer = {}

local function NextFloorUpgradePrice(currentFloorsOwned: number)
	local price = FLOOR_UPGRADE_BASE_PRICE * (FLOOR_PRICE_MULTIPLIER ^ currentFloorsOwned)

	return math.floor(price)
end

local function NextSetupUpgradePrice(currentSetupsOwned: number)
	local price = SETUP_UPGRADE_BASE_PIRCE * (SETUP_PRICE_MULTIPLIER ^ currentSetupsOwned)

	return math.floor(price)
end

function UpgradeBoardServer.HandleNewTable(player: Player, baseModel: Model)
	local actualBase = BaseModule.GetBaseFromPlayer(player)
	if actualBase ~= baseModel then
		warn("Player is not the owner of the base")
		return
	end

	if debounce[player.UserId] then
		return
	end
	debounce[player.UserId] = true

	local playerData = DataManager.GetData(player)
	if not playerData then
		warn("Player data is not found")
		debounce[player.UserId] = nil
		return
	end

	local slotsOwned = DataManager.GetData(player).SlotsOwned
	local nextTableSlot = slotsOwned + 1
	local targetSlotPart = nil

	for _, part in baseModel.Slots:GetChildren() do
		if part:IsA("BasePart") and part:GetAttribute("Slot") then
			if part:GetAttribute("IsOccupied") then
				continue
			end

			if part:GetAttribute("Slot") == nextTableSlot or tonumber(part:GetAttribute("Slot")) == nextTableSlot then
				part:SetAttribute("IsOccupied", true)
				targetSlotPart = part
				break
			end
		end
	end

	if not targetSlotPart then
		RS.Remotes.UpgradeBoardAlert:FireClient(player, ALERT_TYPE.WARNING, "Max tables reached")
		debounce[player.UserId] = nil
		return
	end

	--This is when there is when upgrade available
	local upgradePrice = NextSetupUpgradePrice(slotsOwned)
	if playerData.Cash < upgradePrice then
		RS.Remotes.UpgradeBoardAlert:FireClient(player, ALERT_TYPE.WARNING, "You don't have enough Cash")
		debounce[player.UserId] = nil
		return
	end

	--IF player has enough money then substract it
	DataManager.SubtractCash(player, upgradePrice)
	--Spawn defaut table
	local basicSetup = tableModels:FindFirstChild("Basic Setup"):Clone()

	if basicSetup then
		TableSpawner.SpawnTable(targetSlotPart, basicSetup, baseModel)
		slotsOwned = slotsOwned + 1

		--Sync to Data
		DataManager.IncreaseSlots(player, 1)

		--Update new slot data
		DataManager.UpdateSlot(player, slotsOwned, "Basic")
	end

	--Fire event back to client to update UI (Next Price or Max)
	local currentFloorsOwned = playerData.FloorOwned or 0
	if slotsOwned >= (currentFloorsOwned + 1) * 8 then
		RS.Remotes.UpgradeBoard:FireClient(player, "Table upgrade", "Max", slotsOwned)
	else
		local nextPrice = NextSetupUpgradePrice(slotsOwned)
		RS.Remotes.UpgradeBoard:FireClient(player, "Table upgrade", nextPrice, slotsOwned + 1)
	end

	task.wait(UPGRADE_INTERVAL_TIME)
	debounce[player.UserId] = nil
end

function UpgradeBoardServer.HandleNewFloor(player: Player, baseModel: Model)
	if debounce[player.UserId] then
		return
	end
	debounce[player.UserId] = true

	local actualBase = BaseModule.GetBaseFromPlayer(player)
	if actualBase ~= baseModel then
		debounce[player.UserId] = nil
		return
	end

	local playerData = DataManager.GetData(player)
	local currentFloorsOwned = playerData.FloorOwned
	if currentFloorsOwned >= MAX_FLOORS_UPGRADE then
		RS.Remotes.UpgradeBoardAlert:FireClient(player, ALERT_TYPE.WARNING, "Max floor reached")
		debounce[player.UserId] = nil
		return
	end

	local upgradePrice = NextFloorUpgradePrice(currentFloorsOwned)
	if playerData.Cash < upgradePrice then
		RS.Remotes.UpgradeBoardAlert:FireClient(player, ALERT_TYPE.WARNING, "You don't have enough Cash")
		debounce[player.UserId] = nil
		return
	end

	--PASSED SANITY CHECK
	local previousFloor = baseModel:FindFirstChild("Floor_" .. tostring(currentFloorsOwned))
	if not previousFloor then
		debounce[player.UserId] = nil
		return
	end
	local holeCover = previousFloor.Model:FindFirstChild("HoleCover")
	if holeCover then --Floor 0 khong co hole cover
		holeCover.Transparency = 1
		holeCover.CanCollide = false
	end

	local NextFloorModel = floorModels.FloorDefault:Clone()
	NextFloorModel.Name = "Floor_" .. tostring(currentFloorsOwned + 1)
	NextFloorModel.Parent = baseModel
	NextFloorModel:PivotTo(previousFloor:GetPivot() * CFrame.new(0, FLOOR_HEIGHT, 0))

	--Chuyen slotpart tu trong model sang SlotsFolder
	local slotsModel = NextFloorModel.SlotsModel
	for _, part in slotsModel:GetChildren() do
		if part:IsA("BasePart") and part:GetAttribute("Slot") then
			local attributeValue = tonumber(part:GetAttribute("Slot"))
			local newValue = attributeValue + 8 * (currentFloorsOwned + 1)
			part:SetAttribute("Slot", newValue)
			part.Name = tostring(newValue)
			part.Parent = baseModel.Slots
		end
	end

	--DATA HANLDING--
	DataManager.SubtractCash(player, upgradePrice)
	DataManager.UpdateFloorOwned(player, currentFloorsOwned + 1)

	--Fire event back to client to update UI (Next Price or Max)
	local newFloorsOwned = currentFloorsOwned + 1
	if newFloorsOwned >= MAX_FLOORS_UPGRADE then
		RS.Remotes.UpgradeBoard:FireClient(player, "Floor upgrade", "Max", newFloorsOwned)
	else
		local nextPrice = NextFloorUpgradePrice(newFloorsOwned)
		RS.Remotes.UpgradeBoard:FireClient(player, "Floor upgrade", nextPrice, newFloorsOwned + 1)
	end

	-- CẬP NHẬT LẠI NÚT UPGRADE SETUP (Vì tầng mới đã mở thêm giới hạn slot)
	local slotsOwned = playerData.SlotsOwned
	if slotsOwned >= (newFloorsOwned + 1) * 8 then
		RS.Remotes.UpgradeBoard:FireClient(player, "Table upgrade", "Max", slotsOwned)
	else
		local nextTablePrice = NextSetupUpgradePrice(slotsOwned)
		RS.Remotes.UpgradeBoard:FireClient(player, "Table upgrade", nextTablePrice, slotsOwned + 1)
	end

	task.wait(UPGRADE_INTERVAL_TIME)
	debounce[player.UserId] = nil
end

--Get called by data init
function UpgradeBoardServer.FirstLoadUpgradeBoard(player: Player)
	local playerData = DataManager.GetData(player)
	if not playerData then
		warn("Player data not found")
		return
	end

	local floorOwned = playerData.FloorOwned
	local slotsOwned = playerData.SlotsOwned

	if slotsOwned >= (floorOwned + 1) * 8 then
		RS.Remotes.UpgradeBoard:FireClient(player, "Table upgrade", "Max", slotsOwned)
	else
		local nextPrice = NextSetupUpgradePrice(slotsOwned)
		RS.Remotes.UpgradeBoard:FireClient(player, "Table upgrade", nextPrice, slotsOwned + 1)
	end

	if floorOwned >= MAX_FLOORS_UPGRADE then
		RS.Remotes.UpgradeBoard:FireClient(player, "Floor upgrade", "Max", floorOwned)
	else
		local nextPrice = NextFloorUpgradePrice(floorOwned)
		RS.Remotes.UpgradeBoard:FireClient(player, "Floor upgrade", nextPrice, floorOwned + 1)
	end
end

Remotes.UpgradeBoard.OnServerEvent:Connect(function(player: Player, upgradeType: string, baseModel: Model)
	if upgradeType == "Table upgrade" then
		UpgradeBoardServer.HandleNewTable(player, baseModel)
	elseif upgradeType == "Floor upgrade" then
		UpgradeBoardServer.HandleNewFloor(player, baseModel)
	end
end)

return UpgradeBoardServer
