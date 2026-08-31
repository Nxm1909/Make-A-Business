--!strict
--SERVICES--
local RS = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--MODULES--
local DataManager = require(ServerScriptService.Services.DataService.DataManager)
local DataTemplate = require(ServerScriptService.Services.DataService.DataTemplate)
local NPCUtil = require(RS.Shared.Utils.NPCUtils)

type EmployeeRecord = DataTemplate.NPCRecord

--UTILS
local npcUtil = require(RS.Shared.Utils.NPCUtils)

--Upgrade tu 9->len 10 la ngung

local EmployeeUpgradeService = {}
local upgradeDebounce = {}

local function StatsAfterUpgrade(currentRecord: EmployeeRecord): EmployeeRecord
	local employeeIndex = currentRecord.Index
	local rarity = currentRecord.Rarity

	local employeeBaseData = npcUtil.GetDataByIndexAndRarity(employeeIndex, rarity)
	if not employeeBaseData then
		warn("Employee base data not found of Index: " .. employeeIndex)
		return
	end

	local newPower = NPCUtil.StatAtLevel(employeeBaseData.Power, employeeBaseData.MaxPower, currentRecord.Level)
	local newCooldown =
		NPCUtil.StatAtLevel(employeeBaseData.Cooldown, employeeBaseData.MaxCooldown, currentRecord.Level)

	currentRecord.Power = newPower
	currentRecord.Cooldown = newCooldown

	return currentRecord
end

local function UpgradeEmployee(player: Player, employeeUUID: string, upgradeAmount: string)
	if upgradeDebounce[player.UserId] then
		return
	end

	upgradeDebounce[player.UserId] = true
	local playerData = DataManager.GetData(player)
	if not playerData then
		warn("Server Lỗi: Không tìm thấy Data của player")
		upgradeDebounce[player.UserId] = nil
		return
	end
	local playerMoney = tonumber(playerData.Cash)
	if not playerMoney then
		warn("Lỗi Data: Tiền của người chơi không phải là số hợp lệ!")
		upgradeDebounce[player.UserId] = nil
		return
	end
	playerData.Cash = playerMoney

	--if correct then get the employee record
	local employeeRecord = DataManager.GetNPCRecord(player, employeeUUID)
	if not employeeRecord then
		warn("Server Lỗi: Không tìm thấy NPC Record trong Data với UUID:", employeeUUID)
		upgradeDebounce[player.UserId] = nil
		return
	end

	if employeeRecord.Level >= NPCUtil.MAX_LEVEL_UPGRADE then
		warn("Server Lỗi: Nhân viên đã đạt Max Level!")
		upgradeDebounce[player.UserId] = nil
		return
	end

	local upgradeCost, levelsBought = NPCUtil.GetUpgradeCost(
		employeeRecord.Index,
		employeeRecord.Rarity,
		employeeRecord.Level,
		upgradeAmount,
		playerMoney
	)
	if upgradeCost == 0 or levelsBought == 0 then
		warn("Something wrong with upgrade cost")
		upgradeDebounce[player.UserId] = nil
		return
	end
	--check if player has enough money to upgrade or not
	if playerMoney < upgradeCost then
		warn("Server Lỗi: Người chơi không đủ tiền! Cần:", upgradeCost, "nhưng chỉ có:", playerMoney)
		RS.Remotes.Inventory.InventoryAlert:FireClient(player)
		upgradeDebounce[player.UserId] = nil
		return
	end

	DataManager.SubtractCash(player, upgradeCost)

	-- Tăng level LÊN TRƯỚC RỒI MỚI TÍNH CHỈ SỐ MỚI
	employeeRecord.Level += levelsBought

	--Update employeeRecord
	local newRecord = StatsAfterUpgrade(employeeRecord)
	if newRecord then
		DataManager.UpdateNPCRecord(player, employeeUUID, newRecord)
	end

	--Upgrade successful send event current level back to client to calculate power and cooldown
	RS.Remotes.BaseEvents.UpgradeEmployee:FireClient(player, employeeUUID, employeeRecord.Level)
	print("Upgraded " .. upgradeAmount .. "Levels")
	upgradeDebounce[player.UserId] = nil
end

task.spawn(function()
	RS.Remotes.BaseEvents.UpgradeEmployee.OnServerEvent:Connect(UpgradeEmployee)
end)

return EmployeeUpgradeService
