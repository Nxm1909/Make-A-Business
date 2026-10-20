--Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")

--ProfileStore
local ProfileStore = require(ServerScriptService.Services.DataService.ProfileStore)

--Modules
local Base = require(ServerScriptService.Services.Core.Base)
local IncomeService = require(ServerScriptService.Services.EconomyService.IncomeService)
local UpgradeBoardServer = require(ServerScriptService.Services.Core.UpgradeBoardServer)

local function GetStoreName()
	return RunService:IsStudio() and "Test" or "Live"
end

local Template = require(ServerScriptService.Services.DataService.DataTemplate)
local DataManager = require(ServerScriptService.Services.DataService.DataManager)
local NPCUtils = require(RS.Shared.Utils.NPCUtils)

--Access Profile Store
local PlayerStore = ProfileStore.New(GetStoreName(), Template)

--Add playerstore into datamanager
DataManager.PlayerStore = PlayerStore
DataManager.Template = Template

-- Income has one server-wide lifecycle, independent of player session count.
IncomeService.Init({
	Players = Players,
	Heartbeat = RunService.Heartbeat,
	Data = DataManager,
	Setups = require(RS.Shared.Data.SetupData),
	IncomeVisual = RS.Remotes.BaseEvents.EmployeeMoneyBar,
	Now = os.time,
})
IncomeService.Start()
game:BindToClose(IncomeService.Stop)

--Create leaderstats and sync player data
local function InitializeData(player: Player, profile: typeof(ProfileStore:StartSessionAsync()))
	local leaderstats = Instance.new("Folder", player)
	leaderstats.Name = "leaderstats"

	local cash = Instance.new("IntValue", leaderstats)
	cash.Name = "Cash"
	cash.Value = profile.Data.Cash

	local SlotsOwned = Instance.new("IntValue", leaderstats)
	SlotsOwned.Name = "SlotsOwned"
	SlotsOwned.Value = profile.Data.SlotsOwned

	local FloorOwned = Instance.new("IntValue", leaderstats)
	FloorOwned.Name = "Floors"
	FloorOwned.Value = profile.Data.FloorOwned

	-- Data Migration: Reset NPC stats to base and remove Level
	for _, record in pairs(profile.Data.NPCRecords) do
		local npcData = NPCUtils.GetDataByIndexAndRarity(record.Index, record.Rarity)
		if npcData then
			record.Power = npcData.Power
			record.Cooldown = npcData.Cooldown
		end
		record.Level = nil
	end

	--Process player's offline money
	IncomeService.ProcessOfflineIncome(player)

	--Initialize player's inventory
	RS.Remotes.Inventory.GetInventory:FireClient(player, "LoadAll", profile.Data.OwnedSetups, profile.Data.NPCRecords)

	--Reload upgradeBoard ui
	UpgradeBoardServer.FirstLoadUpgradeBoard(player)
end

local function PlayerAdded(player: Player)
	local profile = PlayerStore:StartSessionAsync("Player_" .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if profile ~= nil then
		profile:AddUserId(player.UserId)
		profile:Reconcile()

		--Handle Session locking
		profile.OnSessionEnd:Connect(function()
			DataManager.Profiles[player] = nil
			player:Kick("Profile session end - please rejoin!")
		end)

		if player.Parent == Players then
			DataManager.Profiles[player] = profile
			InitializeData(player, profile)
			Base.LoadExistedFloors(player)
			Base.LoadExistedTables(player)
		else
			profile:EndSession()
		end
	else
		player:Kick("Data error occurred. Please Rejoin!.")
	end
end

--early joiners
for _, player in Players:GetPlayers() do
	task.spawn(PlayerAdded, player)
end

Players.PlayerAdded:Connect(PlayerAdded)

Players.PlayerRemoving:Connect(function(player)
	local profile = DataManager.Profiles[player]
	if not profile then
		return
	end --Somehow the session is ended above
	--Save last played time
	DataManager.SaveLastPlayedTime(player)

	profile:EndSession()
	DataManager.Profiles[player] = nil
end)
