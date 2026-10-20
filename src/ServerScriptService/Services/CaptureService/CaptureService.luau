local Rules = require(script.Parent.CaptureRules)
local CaptureService = {}
local context, running
local sessions, claims, lastRequests = {}, {}, {}
local connections, characterConnections = {}, {}

local function finish(player, reason, knockback)
	local session = sessions[player]
	if not session then return end
	sessions[player], claims[session.Employee] = nil, nil
	context.World.Release(player, session.Employee)
	if knockback then context.World.Knockback(player) end
	if reason then context.Notice(player, reason) end
end

function CaptureService.Init(dependencies)
	assert(not running, "Stop capture before Init")
	context = dependencies
	assert(context.World and context.Data and context.Settings and context.Now, "Missing capture dependencies")
end

function CaptureService.RequestCapture(player, employee)
	if not running then return false end
	local now = context.Now()
	if now - (lastRequests[player] or -math.huge) < context.Settings.RequestInterval.Value then return false end
	lastRequests[player] = now
	if sessions[player] then context.Notice(player, "AlreadyCarrying"); return false end
	local actor, info = context.World.Actor(player), context.World.Employee(employee)
	if not actor or not info then context.Notice(player, "InvalidTarget"); return false end
	if claims[employee] then context.Notice(player, "AlreadyClaimed"); return false end
	local rejection = Rules.RejectCapture(actor.Alive, actor.NetEquipped,
		(actor.Position - info.Position).Magnitude, context.Settings.CaptureRange.Value)
	if rejection then context.Notice(player, rejection); return false end
	local session = { Employee = employee, Deadline = now + context.Settings.CaptureDuration.Value, Previous = actor.Position }
	sessions[player], claims[employee] = session, player
	if not context.World.Carry(player, employee, session.Deadline) then
		finish(player, "NotReady", false)
		return false
	end
	context.Notice(player, "Caught")
	return true
end

function CaptureService.Step(deltaTime)
	if not running then return end
	local now = context.Now()
	for player, session in sessions do
		local actor = context.World.Actor(player)
		if now >= session.Deadline then
			finish(player, "Escaped", true)
		elseif not actor or not actor.Alive or not actor.CarryEquipped then
			finish(player, "Cancelled", false)
		elseif (actor.Position - session.Previous).Magnitude > context.Settings.MaxTravelSpeed.Value * deltaTime + 12 then
			finish(player, "Cancelled", false)
		else
			local line, zone = context.World.Boundary(), context.World.HomeZone()
			if Rules.CrossedHome(session.Previous, actor.Position, line.CFrame, line.Size.Z, zone.Size.Y) then
				local info = context.World.Employee(session.Employee)
				if info and context.Data.Grant(player, info, context.Settings.InventoryCapacity.Value) then
					finish(player, "Delivered", false)
				else
					context.Notice(player, "InventoryFull")
				end
			end
			if sessions[player] == session then session.Previous = actor.Position end
		end
	end
end

function CaptureService.Place(player, station)
	if not running then return false end
	local rejection = context.World.CheckStation(player, station)
	if rejection then context.Notice(player, rejection); return false end
	local profile = context.Data.GetData(player)
	if not profile or #profile.Owned == 0 then context.Notice(player, "NoEmployee"); return false end
	local employee = context.Data.Place(player, context.World.SlotNumber(station))
	if not employee then context.Notice(player, "SlotFull"); return false end
	context.World.Place(station, employee)
	context.Notice(player, "Placed")
	return true
end

function CaptureService.BuySpeed(player)
	if not running or not context.World.NearSpeedShop(player) then return false end
	local rejection = context.Data.BuySpeed(player, context.Settings.SpeedPrice.Value)
	if rejection then context.Notice(player, rejection); return false end
	context.World.ApplySpeed(player)
	context.Notice(player, "SpeedBought")
	return true
end

local function addPlayer(player)
	context.Data.AddPlayer(player)
	characterConnections[player] = player.CharacterAdded:Connect(function(character)
		finish(player, nil, false)
		context.World.Prepare(player, character)
	end)
	if player.Character then context.World.Prepare(player, player.Character) end
	context.Notice(player, "Ready")
end

function CaptureService.Start()
	assert(context, "Init capture first")
	if running then return end
	running = true
	table.insert(connections, context.Players.PlayerAdded:Connect(addPlayer))
	table.insert(connections, context.Players.PlayerRemoving:Connect(function(player)
		finish(player, nil, false)
		if characterConnections[player] then characterConnections[player]:Disconnect(); characterConnections[player] = nil end
		context.World.RemovePlayer(player); context.Data.RemovePlayer(player); lastRequests[player] = nil
	end))
	table.insert(connections, context.Request.OnServerEvent:Connect(CaptureService.RequestCapture))
	table.insert(connections, context.Heartbeat:Connect(CaptureService.Step))
	for _, player in context.Players:GetPlayers() do addPlayer(player) end
end

function CaptureService.Stop()
	if not running then return end
	running = false
	for player in sessions do finish(player, nil, false) end
	for _, connection in connections do connection:Disconnect() end
	for player, connection in characterConnections do connection:Disconnect(); context.World.RemovePlayer(player) end
	context.World.Stop()
	context.Data.Clear()
	table.clear(connections); table.clear(characterConnections); table.clear(lastRequests)
	table.clear(sessions); table.clear(claims)
end

return CaptureService
