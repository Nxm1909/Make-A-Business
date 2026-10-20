-- Prototype bootstrap. All world/UI/events/configuration are authored in Edit.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local definitions = RS:WaitForChild("CapturePrototype")
local settings = definitions.Settings
if not settings.Enabled.Value then return end

local root = workspace:WaitForChild("EmployeeCapture")
local services = script.Parent.Services
local Capture = require(services.CaptureService.CaptureService)
local World = require(services.CaptureService.CaptureWorld)
local DataFactory = require(services.CaptureService.CaptureSessionData)
local income = require(services.EconomyService.IncomeService).Create()
local events = definitions.Events
local data
local status = {}
local function notice(player, message)
	if player.Parent ~= Players then return end
	if message then status[player] = message end
	local profile = data.GetData(player)
	if not profile then return end
	events.StateChanged:FireClient(player, { Message = status[player] or "Ready",
		OwnedCount = #profile.Owned, Cash = profile.Cash, SpeedPurchased = profile.SpeedPurchased })
end

data = DataFactory.Create(function(player) notice(player) end)
World.Init({ Root = root, Definitions = definitions, Settings = settings, Data = data })
Capture.Init({ Players = Players, Heartbeat = RunService.Heartbeat, Request = events.CaptureRequest,
	Settings = settings, Now = function() return workspace:GetServerTimeNow() end,
	World = World, Data = data, Notice = notice })
income.Init({ Players = Players, Heartbeat = RunService.Heartbeat, Data = data,
	IncomeVisual = events.IncomePaid, Now = os.time })

local connections = {}
for _, station in root.Stations:GetChildren() do
	table.insert(connections, station.Pad.PlaceEmployee.Triggered:Connect(function(player) Capture.Place(player, station) end))
end
table.insert(connections, root.SpeedShop.BuySpeed.Triggered:Connect(Capture.BuySpeed))
table.insert(connections, events.SyncRequest.OnServerEvent:Connect(function(player) notice(player) end))
table.insert(connections, Players.PlayerRemoving:Connect(function(player) status[player] = nil end))
Capture.Start()
income.Start()

game:BindToClose(function()
	income.Stop()
	Capture.Stop()
	for _, connection in connections do connection:Disconnect() end
end)
