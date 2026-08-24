local DataManager = {}

--SERVICES
local RS = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--Data template
local dataTemplate = require(ServerScriptService.Services.DataService.DataTemplate)

type NPCRecord = dataTemplate.NPCRecord

--Store Profiles
DataManager.Profiles = {}

function DataManager.AddCash(player: Player, amount: number)
	local profile = DataManager.Profiles[player]
	if not profile then
		return
	end

	profile.Data.Cash += amount
	player.leaderstats.Cash.Value = profile.Data.Cash
	--RS.Remotes.UpdateCash:FireClient(player, profile.Data.Cash)
end

function DataManager.UpdateCash(player: Player, amount: number)
	local profile = DataManager.Profiles[player]
	if not profile then
		return
	end

	profile.Data.Cash = amount
	player.leaderstats.Cash.Value = profile.Data.Cash
	--RS.Remotes.UpdateCash:FireClient(player, profile.Data.Cash)
end

function DataManager.SubtractCash(player: Player, amount: number)
	local profile = DataManager.Profiles[player]
	if not profile then
		return
	end

	profile.Data.Cash -= amount
	player.leaderstats.Cash.Value = profile.Data.Cash
	--RS.Remotes.UpdateCash:FireClient(player, profile.Data.Cash)
end

function DataManager.IncreaseSlots(player: Player, amount: number)
	local profile = DataManager.Profiles[player]
	if not profile then
		return
	end

	profile.Data.SlotsOwned += amount
	player.leaderstats.SlotsOwned.Value = profile.Data.SlotsOwned
end

function DataManager.AddSetup(player: Player, itemIndex: string, amount: number)
	local playerProfile = DataManager.Profiles[player]
	if not playerProfile then
		return
	end

	if not playerProfile.Data.OwnedSetups[itemIndex] then
		playerProfile.Data.OwnedSetups[itemIndex] = 0
	end

	playerProfile.Data.OwnedSetups[itemIndex] += amount
end

function DataManager.RemoveSetup(player: Player, itemIndex: string, amount: number)
	local playerProfile = DataManager.Profiles[player]
	if not playerProfile then
		return
	end

	if not playerProfile.Data.OwnedSetups[itemIndex] then
		return
	end

	playerProfile.Data.OwnedSetups[itemIndex] -= amount
	if playerProfile.Data.OwnedSetups[itemIndex] < 0 then
		playerProfile.Data.OwnedSetups[itemIndex] = 0
	end
end

function DataManager.AddNPCRecord(player: Player, npcUUID: string, npcRecord)
	local playerProfile = DataManager.Profiles[player]
	if not playerProfile then
		return
	end

	if playerProfile.Data.NPCRecords[npcUUID] then
		warn("Some how this id is existed pls rejoin")
		return
	end

	playerProfile.Data.NPCRecords[npcUUID] = npcRecord
end

function DataManager.GetNPCRecord(player: Player, npcUUID: string)
	local playerProfile = DataManager.Profiles[player]
	if not playerProfile then
		return
	end

	local npcRecord = playerProfile.Data.NPCRecords[npcUUID]
	if not npcRecord then
		return nil
	end

	return npcRecord
end

function DataManager.UpdateNPCRecord(player: Player, npcUUID: string, newRecord: NPCRecord)
	local playerProfile = DataManager.Profiles[player]
	if not playerProfile then
		return
	end

	if playerProfile.Data.NPCRecords[npcUUID] then
		playerProfile.Data.NPCRecords[npcUUID] = newRecord
	end

	return
end

function DataManager.RemoveNPCRecord(player: Player, npcUUID: string)
	local playerProfile = DataManager.Profiles[player]
	if not playerProfile then
		return
	end

	local npcRecord = DataManager.GetNPCRecord(player, npcUUID)
	if not npcRecord then
		return
	end

	playerProfile.Data.NPCRecords[npcUUID] = nil
end

function DataManager.ChangeNPCEquippedSlot(player: Player, npcUUID: string, slotNum: number)
	local playerProfile = DataManager.Profiles[player]
	if not playerProfile then
		return
	end
	playerProfile.Data.NPCRecords[npcUUID].EquippedSlot = slotNum
	playerProfile.Data.NPCRecords[npcUUID].isEquipped = true
end

function DataManager.UpdateSlot(player: Player, slotNumber: number, setupIndex: string?, employeeUUID: string?)
	local playerProfile = DataManager.Profiles[player]
	if not playerProfile then
		return
	end

	-- Đảm bảo Slot tồn tại trước (không ghi đè dữ liệu cũ)
	if not playerProfile.Data.Slots[slotNumber] then
		playerProfile.Data.Slots[slotNumber] = {
			Setup = nil,
			Employee = nil,
		}
	end

	-- Chỉ cập nhật field nào được truyền vào (không nil)
	if setupIndex ~= nil then
		playerProfile.Data.Slots[slotNumber].Setup = setupIndex
	end

	if employeeUUID ~= nil then
		playerProfile.Data.Slots[slotNumber].Employee = employeeUUID
	end
end

function DataManager.GetData(player: Player)
	local profile = DataManager.Profiles[player]
	if not profile then
		return nil
	end

	return profile.Data
end

function DataManager.GetPlayerDataAtSlot(player: Player, slotNumber: number | string)
	local num = tonumber(slotNumber)
	local playerData = DataManager.GetData(player)
	if not playerData then
		return nil
	end

	return playerData.Slots[slotNumber]
end
function DataManager.GetSetupQuantity(player: Player, setupIndex: string): number
	local profile = DataManager.Profiles[player]
	if not profile then
		return 0
	end

	return profile.Data.OwnedSetups[setupIndex] or 0
end

function DataManager.UpdateFloorOwned(player: Player, newValue: number)
	local playerData = DataManager.GetData(player)
	if not playerData then
		return
	end

	playerData.FloorOwned = newValue
	player.leaderstats.Floors.Value = newValue
	return
end

--This get called every time player leaves the game or
--everytime there is money added into uncollected cash
function DataManager.SaveLastPlayedTime(player: Player)
	local profile = DataManager.Profiles[player]

	if not profile then
		return
	end
	profile.Data.LastPlayed = os.time()
	return
end

function DataManager.AddUncollectedCash(player: Player, amount: number)
	local profile = DataManager.Profiles[player]

	if not profile then
		return
	end
	profile.Data.UncollectedCash += amount

	local currentUncollectedCash = profile.Data.UncollectedCash
	--TODO: fire event de sync voi money pad
	RS.Remotes.BaseEvents.UpdateMoneyPad:FireClient(player, currentUncollectedCash)
	return
end

function DataManager.CollectUncollectedCash(player: Player)
	local profile = DataManager.Profiles[player]

	if not profile then
		return
	end

	DataManager.AddCash(player, profile.Data.UncollectedCash)
	profile.Data.UncollectedCash = 0
	return
end

function DataManager.ResetData(player: Player)
	local profile = DataManager.Profiles[player]

	if profile and DataManager.Template then
		-- Tạo một bản sao sạch sẽ của Template mặc định
		local cleanData = {}
		for key, value in pairs(DataManager.Template) do
			-- Nếu value là bảng (table) thì clone nhẹ, còn giá trị thường thì gán thẳng
			if type(value) == "table" then
				cleanData[key] = table.clone(value)
			else
				cleanData[key] = value
			end
		end

		-- Ghi đè toàn bộ Data hiện tại bằng Data rỗng
		profile.Data = cleanData

		-- Kick người chơi. ProfileStore sẽ tự động LƯU CÁI DATA RỖNG này một cách an toàn
		player:Kick("Data ressetted. Please rejoin!")
	else
		warn("Can't find Profile or Template")
	end
end

return DataManager
