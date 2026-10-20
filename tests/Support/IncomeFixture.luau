-- Fakes only: no Players, DataStore, real remotes, task loops or clock reads.
local Fixture = {}

function Fixture.signal()
	local signal = { connections = {} }
	function signal:Connect(callback)
		local connection = { Connected = true, callback = callback }
		function connection:Disconnect() self.Connected = false end
		table.insert(self.connections, connection)
		return connection
	end
	function signal:Fire(...)
		for _, connection in table.clone(self.connections) do
			if connection.Connected then connection.callback(...) end
		end
	end
	function signal:Count()
		local count = 0
		for _, connection in self.connections do if connection.Connected then count += 1 end end
		return count
	end
	return signal
end

function Fixture.new(sources)
	local f = { Now = 100000, Profiles = {}, PlayerList = {}, Grants = {}, Visuals = {}, PadUpdates = {} }
	f.Modules = sources:Clone() -- detached module tree: every test gets fresh service state
	f.Service = require(f.Modules.IncomeService)
	f.Heartbeat, f.Removing, f.Added = Fixture.signal(), Fixture.signal(), Fixture.signal()
	f.Players = { PlayerRemoving = f.Removing, PlayerAdded = f.Added }
	function f.Players:GetPlayers() return table.clone(f.PlayerList) end
	f.Data = { Profiles = f.Profiles }
	function f.Data.GetData(player)
		local profile = f.Profiles[player]
		return profile and profile.Data
	end
	function f.Data.GetNPCRecord(player, uuid)
		local data = f.Data.GetData(player)
		return data and data.NPCRecords[uuid]
	end
	function f.Data.AddUncollectedCash(player, amount)
		assert(amount == amount and math.abs(amount) < math.huge and amount % 1 == 0, "invalid currency grant")
		local data = assert(f.Data.GetData(player), "no fake profile")
		data.UncollectedCash += amount
		table.insert(f.Grants, { Player = player, Amount = amount })
		-- Same public notification contract as the unchanged DataManager.
		table.insert(f.PadUpdates, { Player = player, Amount = data.UncollectedCash })
	end
	f.Setups = { Basic = { MoneyMultiply = 1, CooldownReduction = 0 } }
	f.VisualRemote = {}
	function f.VisualRemote:FireClient(player, payload)
		table.insert(f.Visuals, { Player = player, Payload = payload })
	end
	f.Dependencies = { Players = f.Players, Heartbeat = f.Heartbeat, Data = f.Data,
		Setups = f.Setups, IncomeVisual = f.VisualRemote, Now = function() return f.Now end }
	function f:Init() self.Service.Init(self.Dependencies) end
	function f:Start() self:Init(); self.Service.Start() end
	function f:AddPlayer(id, cooldown, power)
		local player = { UserId = id, Parent = self.Players }
		local uuid = "employee-" .. id
		self.Profiles[player] = { Data = { LastPlayed = 0, Slots = { [1] = { Setup = "Basic", Employee = uuid } },
			NPCRecords = { [uuid] = { Power = power or 20, Cooldown = cooldown or 1 } }, UncollectedCash = 0 } }
		table.insert(self.PlayerList, player)
		return player, self.Profiles[player].Data, uuid
	end
	function f:Tick(count, delta)
		for _ = 1, count do self.Heartbeat:Fire(delta or 0.5) end
	end
	function f:Destroy() self.Service.Stop(); self.Modules:Destroy() end
	return f
end

function Fixture.with(sources, callback)
	local f = Fixture.new(sources)
	local success, message = xpcall(function() callback(f) end, debug.traceback)
	f:Destroy()
	if not success then error(message, 0) end
end

return Fixture
