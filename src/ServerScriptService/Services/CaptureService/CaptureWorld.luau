-- Behaviors for editor-authored objects. This module never creates Instances.
local World = {}
local context
local jobs, originalSpeeds = {}, {}
local physicsJobs = {}

local function restorePhysics(player)
	local job = physicsJobs[player]
	if not job then return end
	physicsJobs[player] = nil
	if job.Thread then pcall(task.cancel, job.Thread) end
	if job.Root.Parent then pcall(job.Root.SetNetworkOwnershipAuto, job.Root) end
end

function World.Init(dependencies) context = dependencies end

local function tool(player, name)
	local character, backpack = player.Character, player:FindFirstChildOfClass("Backpack")
	return (character and character:FindFirstChild(name)) or (backpack and backpack:FindFirstChild(name)) or player:FindFirstChild(name)
end

function World.Actor(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then return nil end
	local net, carry = tool(player, "CaptureNet"), tool(player, "CarriedEmployee")
	return { Position = root.Position, Alive = humanoid.Health > 0, NetEquipped = net and net.Parent == character,
		CarryEquipped = carry and carry.Parent == character, Humanoid = humanoid, Root = root, Carry = carry }
end

function World.Employee(model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return nil end
	local registered = false
	for _, reference in context.Definitions.Registry:GetChildren() do
		if reference.Value == model then registered = true; break end
	end
	if not registered or not model.PrimaryPart or not model.Parent then return nil end
	return { Name = model.DisplayName.Value, Power = model.Power.Value, Position = model.PrimaryPart.Position }
end

function World.Boundary() return context.Root.BoundaryLine end
function World.HomeZone() return context.Root.HomeZone end

function World.Carry(player, employee, deadline)
	local actor = World.Actor(player)
	if not actor or not actor.Carry then return false end
	local carry = actor.Carry
	actor.Humanoid:UnequipTools()
	carry.Parent = player.Backpack
	-- Keep world ownership so destroying a character/Tool cannot destroy the NPC.
	employee.PrimaryPart.Anchored = false
	employee:FindFirstChildOfClass("Humanoid").PlatformStand = true
	actor.Humanoid:EquipTool(carry)
	employee:PivotTo(carry.Handle.CFrame * CFrame.new(0, 1.4, -1))
	local weld = carry.Handle.EmployeeWeld
	weld.Part1 = employee.PrimaryPart; weld.Enabled = true
	carry.CurrentEmployee.Value = employee
	employee.State.Value = "Captured"; employee.Carrier.Value = player; employee.Deadline.Value = deadline
	return true
end

function World.Release(player, employee)
	local carry = tool(player, "CarriedEmployee")
	if carry then
		carry.Handle.EmployeeWeld.Enabled = false
		carry.Handle.EmployeeWeld.Part1 = nil
		carry.CurrentEmployee.Value = nil
	end
	if employee and employee.Parent then
		employee.PrimaryPart.Anchored = true
		employee.Parent = context.Root.Employees
		employee:PivotTo(employee.SpawnPoint.Value.CFrame)
		employee:FindFirstChildOfClass("Humanoid").PlatformStand = false
		employee.State.Value = "Free"; employee.Carrier.Value = nil; employee.Deadline.Value = 0
	end
	if carry then
		local actor = World.Actor(player)
		if actor and carry.Parent == player.Character then actor.Humanoid:UnequipTools() end
		carry.Parent = player
	end
end

function World.Knockback(player)
	local actor = World.Actor(player)
	if not actor or not actor.Alive then return end
	restorePhysics(player)
	-- A server impulse needs temporary authority over the character assembly.
	actor.Root:SetNetworkOwner(nil)
	local direction = -context.Root.BoundaryLine.CFrame.RightVector
	actor.Root:ApplyImpulse((direction * context.Settings.Knockback.Value + Vector3.yAxis * context.Settings.KnockbackUp.Value) * actor.Root.AssemblyMass)
	local job = { Root = actor.Root }
	physicsJobs[player] = job
	job.Thread = task.delay(context.Settings.KnockbackAuthorityTime.Value, function()
		if physicsJobs[player] ~= job then return end
		physicsJobs[player] = nil
		if job.Root.Parent then pcall(job.Root.SetNetworkOwnershipAuto, job.Root) end
	end)
end

function World.ApplySpeed(player)
	local actor = World.Actor(player)
	if actor then actor.Humanoid.WalkSpeed = context.Settings.UpgradedSpeed.Value end
end

function World.Prepare(player, character)
	if jobs[player] then pcall(task.cancel, jobs[player]) end
	jobs[player] = task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", 5)
		local backpack = player:WaitForChild("Backpack", 5)
		local carry = backpack and backpack:WaitForChild("CarriedEmployee", 5)
		if humanoid and carry and player.Character == character and player.Parent then
			originalSpeeds[player] = humanoid.WalkSpeed
			carry.Parent = player
			local profile = context.Data.GetData(player)
			if profile and profile.SpeedPurchased then World.ApplySpeed(player)
			else humanoid.WalkSpeed = context.Settings.BaseSpeed.Value end
		end
		jobs[player] = nil
	end)
end

function World.CheckStation(player, station)
	if typeof(station) ~= "Instance" or station.Parent ~= context.Root.Stations then return "WrongHome" end
	local actor = World.Actor(player)
	if not actor or not actor.Alive then return "NotAlive" end
	if (actor.Position - station.Pad.Position).Magnitude > 12 then return "TooFarStation" end
	local base = station.BaseReference.Value
	if not base or base:GetAttribute("Owner") ~= player.UserId then return "WrongHome" end
	if station.Occupied.Value then return "SlotFull" end
	return nil
end

local function showWorker(station, visible)
	for _, part in station.WorkerDisplay:GetDescendants() do
		if part:IsA("BasePart") then
			part.Transparency = if visible then part:GetAttribute("DisplayTransparency") else 1
		end
	end
end

function World.Place(station, _)
	station.Occupied.Value = true
	station.OwnerUserId.Value = station.BaseReference.Value:GetAttribute("Owner")
	showWorker(station, true)
end

function World.SlotNumber(station) return station.SlotNumber.Value end

function World.NearSpeedShop(player)
	local actor = World.Actor(player)
	return actor and actor.Alive and (actor.Position - context.Root.SpeedShop.Position).Magnitude <= 13
end

function World.RemovePlayer(player)
	restorePhysics(player)
	if jobs[player] then pcall(task.cancel, jobs[player]); jobs[player] = nil end
	local actor = World.Actor(player)
	if actor and originalSpeeds[player] then actor.Humanoid.WalkSpeed = originalSpeeds[player] end
	originalSpeeds[player] = nil
	for _, station in context.Root.Stations:GetChildren() do
		if station.OwnerUserId.Value == player.UserId then
			station.Occupied.Value = false; station.OwnerUserId.Value = 0; showWorker(station, false)
		end
	end
end

function World.Stop()
	for player in physicsJobs do restorePhysics(player) end
	for player in jobs do World.RemovePlayer(player) end
end

return World
