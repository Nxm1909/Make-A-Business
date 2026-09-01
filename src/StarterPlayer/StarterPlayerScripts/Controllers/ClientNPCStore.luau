local RS = game:GetService("ReplicatedStorage")

local ClientNPCStore = {}

ClientNPCStore.Records = {}

--OBSERVER PATTERN--
ClientNPCStore.RecordAdded = Instance.new("BindableEvent")
ClientNPCStore.RecordUpdated = Instance.new("BindableEvent")
ClientNPCStore.RecordRemoved = Instance.new("BindableEvent")

function ClientNPCStore.AddRecord(uuid: string, record: any)
	ClientNPCStore.Records[uuid] = record
	ClientNPCStore.RecordAdded:Fire(uuid, record)
end

function ClientNPCStore.UpdateRecord(uuid: string, newRecord: any)
	ClientNPCStore.Records[uuid] = newRecord
	ClientNPCStore.RecordUpdated:Fire(uuid, newRecord)
end

function ClientNPCStore.GetRecord(uuid: string)
	return ClientNPCStore.Records[uuid]
end

function ClientNPCStore.RemoveRecord(uuid: string)
	ClientNPCStore.Records[uuid] = nil
	ClientNPCStore.RecordRemoved:Fire(uuid)
end

function ClientNPCStore.SetAllRecords(records: any)
	ClientNPCStore.Records = records
end

RS.Remotes.Inventory.GetInventory.OnClientEvent:Connect(function(action: string, ...)
	if action == "LoadAll" then
		--First called when join the game, called in DataInit
		local _, ownedNPCs = ...
		if ownedNPCs then
			for npcUUID, npcRecord in pairs(ownedNPCs) do
				ClientNPCStore.AddRecord(npcUUID, npcRecord)
			end
		end
	elseif action == "AddNPC" then
		-- Server gửi về khi mua NPC mới thành công
		-- InventoryService.AddNPC sẽ FireClient(player, "AddNPC", npcUUID, npcBaseRecord)
		local npcUUID, npcRecord = ...
		ClientNPCStore.AddRecord(npcUUID, npcRecord)
	elseif action == "UpdateNPC" then
		local npcUUID, npcRecord = ...
		ClientNPCStore.UpdateRecord(npcUUID, npcRecord)
	elseif action == "RemoveNPC" then
		-- Server gửi về khi NPC bị xóa khỏi kho
		-- InventoryService.RemoveNPC sẽ FireClient(player, "RemoveNPC", npcUUID)
		local npcUUID = ...
		ClientNPCStore.RemoveRecord(npcUUID)
	elseif action == "SwapNPC" then
		local oldUUID, newUUID, slotNumber = ...

		--TODO: khong xoa card ma chi hien thi equipped va unequip thoi
		--Them card cua NPC cu vao
		local oldEmployeeRecord = ClientNPCStore.GetRecord(oldUUID)
		local newEmployeeRecord = ClientNPCStore.GetRecord(newUUID)

		if not oldEmployeeRecord or not newEmployeeRecord then
			warn("Employee records are not found in local storage, can't swap employees")
			return
		end
		if oldUUID then
			oldEmployeeRecord.isEquipped = false
			oldEmployeeRecord.EquippedSlot = nil
			ClientNPCStore.UpdateRecord(oldUUID, oldEmployeeRecord)
		end

		--Xoa card cua npc cu di
		if newUUID then
			newEmployeeRecord.isEquipped = true
			newEmployeeRecord.EquippedSlot = tonumber(slotNumber)
			ClientNPCStore.UpdateRecord(newUUID, newEmployeeRecord)
		end
	end
end)

return ClientNPCStore
