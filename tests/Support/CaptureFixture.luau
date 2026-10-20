local Fixture = {}
local Signal = require(script.Parent.IncomeFixture).signal

function Fixture.new(sources)
	local f = { Now = 1000, PlayersList = {}, Actors = {}, Notices = {}, Releases = 0, Knockbacks = 0, Placed = 0 }
	f.Modules = sources:Clone()
	f.Service = require(f.Modules.CaptureService)
	f.Data = require(f.Modules.CaptureSessionData).Create(function() end)
	f.Heartbeat, f.Added, f.Removing, f.Request = Signal(), Signal(), Signal(), { OnServerEvent = Signal() }
	f.Players = { PlayerAdded = f.Added, PlayerRemoving = f.Removing }
	function f.Players:GetPlayers() return table.clone(f.PlayersList) end
	f.Settings = {}
	for key, value in { CaptureDuration = 12, RequestInterval = 0.2, CaptureRange = 12, MaxTravelSpeed = 120, InventoryCapacity = 12, SpeedPrice = 100 } do
		f.Settings[key] = { Value = value }
	end
	f.Employee = { Name = "Fred", Power = 20, Position = Vector3.new(-11, 3, 0) }
	f.Line = { CFrame = CFrame.new(), Size = Vector3.new(1, 1, 100) }
	f.Zone = { Size = Vector3.new(100, 32, 100) }
	f.World = {
		Actor = function(player) return f.Actors[player] end,
		Employee = function(employee) return if employee == f.Employee then employee else nil end,
		Boundary = function() return f.Line end, HomeZone = function() return f.Zone end,
		Carry = function(player) f.Actors[player].CarryEquipped = true; return true end,
		Release = function(player) f.Releases += 1; if f.Actors[player] then f.Actors[player].CarryEquipped = false end end,
		Knockback = function() f.Knockbacks += 1 end,
		CheckStation = function() return f.StationRejection end,
		Place = function() f.Placed += 1 end,
		SlotNumber = function() return 1 end,
		NearSpeedShop = function() return f.NearShop ~= false end,
		ApplySpeed = function() f.SpeedApplied = true end,
		Prepare = function() end, RemovePlayer = function() end, Stop = function() end,
	}
	function f:AddPlayer(id)
		local player = { UserId = id, CharacterAdded = Signal() }
		f.Actors[player] = { Position = Vector3.new(-10, 3, 0), Alive = true, NetEquipped = true, CarryEquipped = false }
		table.insert(f.PlayersList, player); f.Added:Fire(player)
		return player
	end
	f.Player = f:AddPlayer(1)
	f.Service.Init({ Players = f.Players, Heartbeat = f.Heartbeat, Request = f.Request, Settings = f.Settings,
		Now = function() return f.Now end, World = f.World, Data = f.Data,
		Notice = function(player, message) table.insert(f.Notices, { player, message }) end })
	function f:Start() self.Service.Start() end
	function f:Step(delta) self.Now += delta; self.Heartbeat:Fire(delta) end
	function f:Capture(player) return self.Service.RequestCapture(player or self.Player, self.Employee) end
	function f:Deliver()
		self.Actors[self.Player].Position = Vector3.new(1, 3, 0); self:Step(0.1)
	end
	function f:Destroy() if self.Income then self.Income.Stop() end; self.Service.Stop(); self.Modules:Destroy() end
	return f
end

function Fixture.with(sources, callback)
	local f = Fixture.new(sources)
	local ok, message = xpcall(function() callback(f) end, debug.traceback)
	f:Destroy()
	if not ok then error(message, 0) end
end
return Fixture
