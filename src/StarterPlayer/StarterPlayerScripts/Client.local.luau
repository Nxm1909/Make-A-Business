--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local UIFolder = script.Parent.UI
local BaseBillBoard = require(UIFolder:WaitForChild("BaseUI"))
local UpgradeBoardClient = require(UIFolder:WaitForChild("UpgradeBoardClient"))
local ShopController = require(UIFolder:WaitForChild("ShopController"))
local InventoryController = require(UIFolder:WaitForChild("InventoryController"))
local HireNPCUI = require(UIFolder:WaitForChild("HireNPCUI"))
local MoneyPadController = require(UIFolder:WaitForChild("MoneyPadController"))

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
