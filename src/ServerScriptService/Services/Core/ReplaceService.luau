--SERVICES
local RS = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--Modules
local InventoryService = require(ServerScriptService.Services.PlayerService.InventoryService)
local DataManager = require(ServerScriptService.Services.DataService.DataManager)
local Base = require(ServerScriptService.Services.Core.Base)

--ObjectsData
local SetupData = require(RS.Shared.Data.SetupData)

--UTILS
local npcDataUtil = require(RS.Shared.Utils.NPCUtils)

local ReplaceService = {}

function ReplaceService.ReplaceSetup(player: Player, slotNum: number, newSetupIndex: string)
	local playerDataAtSlot = DataManager.GetPlayerDataAtSlot(player, slotNum)
	if not playerDataAtSlot then
		return
	end

	local employeeAtSlot = playerDataAtSlot.Employee
	--verify
	local playerData = DataManager.GetData(player)
	if not playerData then
		return
	end

	-- Khi lưu vào DataStore, key là số nguyên sẽ bị biến thành chuỗi (String)
	-- Nên ta phải gọi tostring(slotNum) để chắc chắn lấy được data
	local slotData = playerData.Slots[tostring(slotNum)] or playerData.Slots[slotNum]
	if not slotData or not slotData.Setup then
		warn("No setup at slot " .. slotNum)
		return
	end

	local oldSetupIndex = slotData.Setup

	--Sanity check
	if not InventoryService.HasSetup(player, newSetupIndex) then
		warn(player.Name .. " doesn't own Setup: " .. newSetupIndex)
		return
	end

	--Swap newSetup with oldsetup
	InventoryService.SwapSetup(player, oldSetupIndex, newSetupIndex)
	DataManager.UpdateSlot(player, slotNum, newSetupIndex, nil) --Nil la vi tri cho employee, cho nil de replace moi setup thoi

	local newSetupName = SetupData[newSetupIndex].Name
	Base.ReplaceSetupAtSlot(player, slotNum, newSetupName)

	--Khi table moi spawn thi can spawn lai employee o table do luon
	ReplaceService.ReplaceEmployee(player, slotNum, employeeAtSlot)
end

function ReplaceService.ReplaceEmployee(player: Player, slotNum: number, newEmployeeUUID: string)
	local playerData = DataManager.GetData(player)
	if not playerData then
		return
	end

	local slotData = playerData.Slots[slotNum] or playerData.Slots[tostring(slotNum)]
	if not slotData then
		warn("Khong co data tai slot " .. slotNum)
		return
	end

	local oldEmployeeUUID = slotData.Employee

	--Sanity check
	--Kiem tra player co so huu employee can thay vao khong ?
	if not InventoryService.HasNPC(player, newEmployeeUUID) then
		warn(player.Name .. " khong so huu employee")
		return
	end

	--Kiem tra xem employee thay vao do da duoc dat vao trong slot nao hay chua
	local newEmployeeRecord = DataManager.GetNPCRecord(player, newEmployeeUUID)
	if newEmployeeRecord.isEquipped == true and newEmployeeRecord.EquippedSlot ~= nil then
		-- TRỪ KHI ta đang spawn lại chính employee đó vào lại slot (trường hợp replace setup)
		if newEmployeeUUID ~= oldEmployeeUUID then
			warn("This employee has been equipped at slot: " .. tostring(newEmployeeRecord.EquippedSlot))
			return
		end
	end

	--Trong NPCRecord co equippedAtSlot, kiem tra xem co dung slot hien tai khong
	local oldEmployeeRecord = DataManager.GetNPCRecord(player, oldEmployeeUUID)

	--Neu employee chua ton tai (setup moi mua thi set equippedSlot cho record va hide khoi inventory)
	if oldEmployeeRecord == nil then
		DataManager.ChangeNPCEquippedSlot(player, newEmployeeUUID, slotNum)
		--Update trang thai cua employee
		newEmployeeRecord.EquippedSlot = slotNum
		newEmployeeRecord.isEquipped = true
		RS.Remotes.Inventory.GetInventory:FireClient(player, "UpdateNPC", newEmployeeUUID, newEmployeeRecord)
	else
		local currentSlotEquipped = oldEmployeeRecord.EquippedSlot
		if not tonumber(currentSlotEquipped) == slotNum then
			warn(
				"slot equip trong npcrecord dang khac voi hien tai, Nhan duoc: "
					.. slotNum
					.. " trong data "
					.. currentSlotEquipped
			)
			return
		end

		--SwapNPC trong Inventory (Chỉ swap nếu đây là 2 employee khác nhau)
		if newEmployeeUUID ~= oldEmployeeUUID then
			InventoryService.SwapNPC(player, oldEmployeeUUID, newEmployeeUUID, slotNum)
		end
	end

	--Update thong tin cho data cua slot
	DataManager.UpdateSlot(player, slotNum, nil, newEmployeeUUID)

	local newEmployeeRecord = DataManager.GetNPCRecord(player, newEmployeeUUID)
	local npcBaseData = npcDataUtil.GetDataByIndexAndRarity(newEmployeeRecord.Index, newEmployeeRecord.Rarity) --Dung de lay model va name de spawn trong base
	Base.ReplaceEmployeeAtSlot(player, slotNum, npcBaseData.Model)
end
RS.Remotes.Inventory.ReplaceSetup.OnServerEvent:Connect(ReplaceService.ReplaceSetup)
RS.Remotes.Inventory.ReplaceEmployee.OnServerEvent:Connect(ReplaceService.ReplaceEmployee)

return ReplaceService
