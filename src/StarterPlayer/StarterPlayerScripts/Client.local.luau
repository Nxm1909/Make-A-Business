--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local UIFolder = script.Parent.UI
local Controllers = script.Parent.Controllers

local BaseBillBoard = require(UIFolder:WaitForChild("BaseUI"))
local UpgradeBoardClient = require(Controllers:WaitForChild("UpgradeBoardClient"))
local ShopController = require(Controllers:WaitForChild("ShopController"))
local InventoryController = require(Controllers:WaitForChild("InventoryController"))
local HireNPCUI = require(UIFolder:WaitForChild("HireNPCUI"))
local MoneyPadController = require(Controllers:WaitForChild("MoneyPadController"))
local EmployeeUpgradeController = require(Controllers:WaitForChild("EmployeeUpgradeController"))

local Remotes = RS:WaitForChild("Remotes")

Remotes.BaseEvent.OnClientEvent:Connect(function(action: string, baseModel: Model)
	local player = Players.LocalPlayer :: Player
	if action == "Claimed" then
		BaseBillBoard.AddPlayerThumbnail(player, baseModel)
		UpgradeBoardClient.AddSurfaceGui(player, baseModel)
		UpgradeBoardClient.UpdateTableUIDetail(player) --Add upgrade detail when player join
		MoneyPadController.SetAdornee(baseModel)
	end
end)
