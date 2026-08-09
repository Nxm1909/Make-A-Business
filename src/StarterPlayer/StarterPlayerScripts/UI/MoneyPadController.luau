local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

--UTILS--
local FormatText = require(RS.Shared.Utils.FormatText)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local moneyPadUI = playerGui.SurfaceGuis.UncollectedCash

local MoneyPadController = {}

local function UpdateValueOnPad(amount: number)
	local containerFrame = moneyPadUI.ContainerFrame
	local cashText = containerFrame.CashFrame.CashValue
	cashText.Text = FormatText.FormatNumber(amount) .. "$"
end

function MoneyPadController.SetAdornee(baseModel: Model)
	local moneyPad = baseModel:FindFirstChild("MoneyPad")
	if moneyPad then
		local viewPart = moneyPad:FindFirstChild("ShowPad")
		if viewPart then
			moneyPadUI.Adornee = viewPart
		end
	end
end

RS.Remotes.BaseEvents.UpdateMoneyPad.OnClientEvent:Connect(UpdateValueOnPad)
return MoneyPadController
