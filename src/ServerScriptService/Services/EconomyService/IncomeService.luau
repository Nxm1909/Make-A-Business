--!strict
local IncomeCalculator = require(script.Parent.IncomeCalculator)

type Employee = IncomeCalculator.Employee
type Setup = IncomeCalculator.Setup
type Slot = { Setup: string?, Employee: string? }
type PlayerData = { Slots: { [number | string]: Slot }, LastPlayed: number }
type IncomeVisual = { SlotNum: number, Amount: number }

export type Dependencies = {
	Players: Players,
	Heartbeat: RBXScriptSignal,
	Data: {
		GetData: (Player) -> PlayerData?,
		GetNPCRecord: (Player, string) -> Employee?,
		AddUncollectedCash: (Player, number) -> (),
	},
	Setups: { [string]: Setup },
	IncomeVisual: RemoteEvent,
	Now: () -> number,
}

local TICK_INTERVAL = 0.5
local IncomeService = {}
local dependencies: Dependencies? = nil
local running = false
local accumulatedTime = 0
local timers: { [number]: { [string]: number } } = {}
local heartbeatConnection: RBXScriptConnection? = nil
local removingConnection: RBXScriptConnection? = nil

local function getDependencies(): Dependencies
	assert(dependencies, "Call IncomeService.Init before using the service")
	return dependencies
end

local function getSlotRate(context: Dependencies, player: Player, slot: Slot): (IncomeCalculator.Rate?, string?)
	if type(slot) ~= "table" or type(slot.Setup) ~= "string" or slot.Setup == ""
		or type(slot.Employee) ~= "string" or slot.Employee == "" then
		return nil, nil
	end
	local setup = context.Setups[slot.Setup]
	local employee = context.Data.GetNPCRecord(player, slot.Employee)
	if type(setup) ~= "table" or type(employee) ~= "table" then
		return nil, nil
	end
	return IncomeCalculator.GetRate(employee, setup), slot.Employee
end

local function updatePlayer(context: Dependencies, player: Player)
	local data = context.Data.GetData(player)
	if not data or type(data.Slots) ~= "table" then
		timers[player.UserId] = nil
		return
	end

	local playerTimers = timers[player.UserId] or {}
	timers[player.UserId] = playerTimers
	local activeEmployees: { [string]: boolean } = {}
	local visuals: { IncomeVisual } = {}
	for slotKey, slot in data.Slots do
		local slotNumber = tonumber(slotKey)
		if not slotNumber or slotNumber <= 0 or slotNumber % 1 ~= 0 then
			continue
		end
		local rate, uuid = getSlotRate(context, player, slot)
		if not rate or not uuid then
			continue
		end
		activeEmployees[uuid] = true
		local amount, remaining, cycles = IncomeCalculator.Advance(rate, playerTimers[uuid], TICK_INTERVAL)
		playerTimers[uuid] = remaining
		if cycles > 0 then
			context.Data.AddUncollectedCash(player, amount)
			table.insert(visuals, { SlotNum = slotNumber, Amount = amount })
		end
	end
	for uuid in playerTimers do
		if not activeEmployees[uuid] then
			playerTimers[uuid] = nil
		end
	end
	if #visuals > 0 then
		context.IncomeVisual:FireClient(player, visuals)
	end
end

function IncomeService.Init(context: Dependencies)
	assert(not running, "Stop IncomeService before initializing it again")
	assert(context.Players and context.Heartbeat and context.Data and context.Setups and context.IncomeVisual,
		"IncomeService.Init requires Players, Heartbeat, Data, Setups and IncomeVisual")
	assert(type(context.Now) == "function", "IncomeService.Init requires a clock function")
	dependencies = context
	accumulatedTime = 0
	table.clear(timers)
end

function IncomeService.Start()
	local context = getDependencies()
	if running then
		return
	end
	running = true
	removingConnection = context.Players.PlayerRemoving:Connect(function(player: Player)
		timers[player.UserId] = nil
	end)
	heartbeatConnection = context.Heartbeat:Connect(function(deltaTime: number)
		if not running then
			return
		end
		accumulatedTime += deltaTime
		if accumulatedTime < TICK_INTERVAL then
			return
		end
		-- Preserve the existing fixed-tick cadence: one 0.5s step per wake-up,
		-- even after a long frame. Wall-clock catch-up is a separate balance change.
		accumulatedTime = 0
		for _, player in context.Players:GetPlayers() do
			updatePlayer(context, player)
		end
	end)
end

function IncomeService.Stop()
	running = false
	if heartbeatConnection then
		heartbeatConnection:Disconnect()
		heartbeatConnection = nil
	end
	if removingConnection then
		removingConnection:Disconnect()
		removingConnection = nil
	end
	accumulatedTime = 0
	table.clear(timers)
end

function IncomeService.ProcessOfflineIncome(player: Player)
	local context = getDependencies()
	local data = context.Data.GetData(player)
	if not data or type(data.Slots) ~= "table" then
		return
	end
	local duration = IncomeCalculator.GetOfflineDuration(data.LastPlayed, context.Now())
	if duration <= 0 then
		return
	end
	local total = 0
	for _, slot in data.Slots do
		local rate = getSlotRate(context, player, slot)
		if rate then
			total += IncomeCalculator.CalculateOffline(rate, duration)
		end
	end
	-- Data owns UncollectedCash and the existing UpdateMoneyPad notification.
	context.Data.AddUncollectedCash(player, math.floor(total))
end

return IncomeService
