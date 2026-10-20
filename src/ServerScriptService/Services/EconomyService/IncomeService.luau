--!strict
local IncomeCalculator = require(script.Parent.IncomeCalculator)

type Employee = IncomeCalculator.Employee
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
	IncomeVisual: RemoteEvent,
	Now: () -> number,
}

-- Each owner gets private state; the default instance preserves existing callers.
local function create()
	local TICK_INTERVAL = 1
	local IncomeService = {}
	local dependencies: Dependencies? = nil
	local running = false
	local accumulatedTime = 0
	local remainders: { [number]: { [string]: number } } = {}
	local heartbeatConnection: RBXScriptConnection? = nil
	local removingConnection: RBXScriptConnection? = nil

	local function getDependencies(): Dependencies
		assert(dependencies, "Call IncomeService.Init before using the service")
		return dependencies
	end

	local function getSlotRate(context: Dependencies, player: Player, slot: Slot): (number?, string?)
		if type(slot) ~= "table" or type(slot.Setup) ~= "string" or slot.Setup == ""
			or type(slot.Employee) ~= "string" or slot.Employee == "" then
			return nil, nil
		end
		local employee = context.Data.GetNPCRecord(player, slot.Employee)
		if type(employee) ~= "table" then
			return nil, nil
		end
		return IncomeCalculator.GetRate(employee), slot.Employee
	end

	local function updatePlayer(context: Dependencies, player: Player, elapsed: number)
		local data = context.Data.GetData(player)
		if not data or type(data.Slots) ~= "table" then
			remainders[player.UserId] = nil
			return
		end

		local playerRemainders = remainders[player.UserId] or {}
		remainders[player.UserId] = playerRemainders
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
			local amount, remainder = IncomeCalculator.Advance(rate, playerRemainders[uuid], elapsed)
			playerRemainders[uuid] = remainder
			if amount > 0 then
				context.Data.AddUncollectedCash(player, amount)
				table.insert(visuals, { SlotNum = slotNumber, Amount = amount })
			end
		end
		for uuid in playerRemainders do
			if not activeEmployees[uuid] then
				playerRemainders[uuid] = nil
			end
		end
		if #visuals > 0 then
			context.IncomeVisual:FireClient(player, visuals)
		end
	end

	function IncomeService.Init(context: Dependencies)
		assert(not running, "Stop IncomeService before initializing it again")
		assert(context.Players and context.Heartbeat and context.Data and context.IncomeVisual,
			"IncomeService.Init requires Players, Heartbeat, Data and IncomeVisual")
		assert(type(context.Now) == "function", "IncomeService.Init requires a clock function")
		dependencies = context
		accumulatedTime = 0
		table.clear(remainders)
	end

	function IncomeService.Start()
		local context = getDependencies()
		if running then
			return
		end
		running = true
		removingConnection = context.Players.PlayerRemoving:Connect(function(player: Player)
			remainders[player.UserId] = nil
		end)
		heartbeatConnection = context.Heartbeat:Connect(function(deltaTime: number)
			if not running then
				return
			end
			accumulatedTime += deltaTime
			if accumulatedTime < TICK_INTERVAL then
				return
			end
			-- Settle whole seconds once, retaining partial time for the next settlement.
			local elapsed = math.floor(accumulatedTime / TICK_INTERVAL) * TICK_INTERVAL
			accumulatedTime -= elapsed
			for _, player in context.Players:GetPlayers() do
				updatePlayer(context, player, elapsed)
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
		table.clear(remainders)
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
end

local defaultService = create()
return {
	Init = defaultService.Init,
	Start = defaultService.Start,
	Stop = defaultService.Stop,
	ProcessOfflineIncome = defaultService.ProcessOfflineIncome,
	Create = create,
}
