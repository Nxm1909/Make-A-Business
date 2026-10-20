-- Session-only prototype data. No ProfileStore, remotes or Instances.
local SessionData = {}

function SessionData.Create(onChanged)
	local profiles, nextId = {}, 0
	local data = {}

	function data.AddPlayer(player)
		if not profiles[player] then
			profiles[player] = { Cash = 0, UncollectedCash = 0, LastPlayed = 0,
				Owned = {}, Slots = {}, NPCRecords = {}, SpeedPurchased = false }
		end
	end

	function data.GetData(player) return profiles[player] end
	function data.GetNPCRecord(player, uuid)
		local profile = profiles[player]
		return profile and profile.NPCRecords[uuid]
	end

	function data.Grant(player, employee, capacity)
		local profile = profiles[player]
		if not profile or #profile.Owned >= capacity then return false end
		nextId += 1
		table.insert(profile.Owned, { UUID = "prototype-" .. nextId, Name = employee.Name, Power = employee.Power })
		return true
	end

	function data.Place(player, slot)
		local profile = profiles[player]
		if not profile or #profile.Owned == 0 or profile.Slots[slot] then return nil end
		local employee = table.remove(profile.Owned, 1)
		profile.NPCRecords[employee.UUID] = employee
		profile.Slots[slot] = { Setup = "PrototypeDefault", Employee = employee.UUID }
		return employee
	end

	function data.AddUncollectedCash(player, amount)
		local profile = profiles[player]
		if not profile then return end
		profile.UncollectedCash += amount
		profile.Cash += amount -- prototype auto-collect; production money pad is unchanged
		onChanged(player)
	end

	function data.BuySpeed(player, price)
		local profile = profiles[player]
		if not profile then return "NotReady" end
		if profile.SpeedPurchased then return "SpeedMax" end
		if profile.Cash < price then return "NotEnoughCash" end
		profile.Cash -= price
		profile.SpeedPurchased = true
		return nil
	end

	function data.RemovePlayer(player) profiles[player] = nil end
	function data.Clear() table.clear(profiles) end
	return data
end

return SessionData
