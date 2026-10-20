-- Reads editor-authored GUI, messages, registry and Tools; no runtime builders.
local Controller = {}
local context, running
local connections, toolConnections, attached = {}, {}, {}
local latestMessage = "Ready"

function Controller.Init(dependencies)
	assert(not running, "Stop capture controller before Init")
	context = dependencies
end

local function targetEmployee()
	local mouseTarget = context.Mouse.Target
	for _, reference in context.Definitions.Registry:GetChildren() do
		local employee = reference.Value
		if employee and mouseTarget and mouseTarget:IsDescendantOf(employee) then return employee end
	end
	-- Mobile/gamepad fallback: nearest employee, still validated by the server.
	local character = context.Player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	local nearest, distance = nil, context.Definitions.Settings.CaptureRange.Value
	for _, reference in context.Definitions.Registry:GetChildren() do
		local employee = reference.Value
		if employee and employee.PrimaryPart and employee.State.Value == "Free" then
			local candidate = (root.Position - employee.PrimaryPart.Position).Magnitude
			if candidate < distance then nearest, distance = employee, candidate end
		end
	end
	return nearest
end

local function attachNet(net)
	if not net:IsA("Tool") or net.Name ~= "CaptureNet" or attached[net] then return end
	attached[net] = true
	table.insert(toolConnections, net.Activated:Connect(function()
		if running then context.Definitions.Events.CaptureRequest:FireServer(targetEmployee()) end
	end))
end

local function watchCharacter(character)
	table.clear(attached)
	for _, connection in toolConnections do connection:Disconnect() end
	table.clear(toolConnections)
	local backpack = context.Player:WaitForChild("Backpack")
	for _, child in backpack:GetChildren() do attachNet(child) end
	for _, child in character:GetChildren() do attachNet(child) end
	table.insert(toolConnections, backpack.ChildAdded:Connect(attachNet))
	table.insert(toolConnections, character.ChildAdded:Connect(attachNet))
end

local function showSnapshot(snapshot)
	local hud = context.Hud
	latestMessage = snapshot.Message
	local message = context.Definitions.Messages:FindFirstChild(latestMessage)
	if message then hud.Panel.Status.Text = message.Value end
	hud.Panel.Inventory.Text = string.format(hud.InventoryFormat.Value, snapshot.OwnedCount)
	hud.Panel.Cash.Text = string.format(hud.CashFormat.Value, snapshot.Cash)
end

local function render()
	local definitions, hud = context.Definitions, context.Hud
	local now, carrying = context.Now(), nil
	for _, reference in definitions.Registry:GetChildren() do
		local employee = reference.Value
		if employee and employee.Parent then
			local gui = employee.Head.CaptureTimer
			local active = employee.State.Value == "Captured"
			local remaining = math.max(0, employee.Deadline.Value - now)
			gui.Text.Text = if active then string.format(definitions.TimerEmployeeFormat.Value, employee.DisplayName.Value, remaining)
				else string.format(definitions.FreeEmployeeFormat.Value, employee.DisplayName.Value, employee.Power.Value)
			gui.ProgressBg.Visible = active
			gui.ProgressBg.Fill.Size = UDim2.fromScale(math.clamp(remaining / definitions.Settings.CaptureDuration.Value, 0, 1), 1)
			if active and employee.Carrier.Value == context.Player then carrying = remaining end
		end
	end
	hud.Panel.Timer.Text = if carrying then string.format(hud.TimerFormat.Value, carrying) else hud.IdleTimer.Value
end

function Controller.Start()
	assert(context, "Init capture controller first")
	if running then return end
	running = true
	table.insert(connections, context.Definitions.Events.StateChanged.OnClientEvent:Connect(showSnapshot))
	table.insert(connections, context.Player.CharacterAdded:Connect(watchCharacter))
	table.insert(connections, context.RenderStepped:Connect(render))
	if context.Player.Character then watchCharacter(context.Player.Character) end
	context.Definitions.Events.SyncRequest:FireServer()
end

function Controller.Stop()
	running = false
	for _, connection in connections do connection:Disconnect() end
	for _, connection in toolConnections do connection:Disconnect() end
	table.clear(connections); table.clear(toolConnections); table.clear(attached)
end

return Controller
