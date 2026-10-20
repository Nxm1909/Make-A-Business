local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local definitions = RS:WaitForChild("CapturePrototype")
local player = Players.LocalPlayer
local hud = player:WaitForChild("PlayerGui"):WaitForChild("CapturePrototypeHUD")
hud.Enabled = definitions.Settings.Enabled.Value
if not hud.Enabled then return end
local controller = require(script.Parent.Controllers.CaptureController)
controller.Init({ Player = player, Definitions = definitions, Hud = hud,
	Mouse = player:GetMouse(), RenderStepped = RunService.RenderStepped, Now = function() return workspace:GetServerTimeNow() end })
controller.Start()
script.Destroying:Connect(controller.Stop)
