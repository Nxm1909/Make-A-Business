--SERVICES--
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local npcDataUtil = require(RS.Shared.Utils.NPCUtils)
local TextFormatter = require(RS.Shared.Utils.FormatText)
local ClientNPCStore = require(StarterPlayer.StarterPlayerScripts.Controllers.ClientNPCStore)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local inventoryUI = playerGui:WaitForChild("Inventory")
local containerFrame = inventoryUI:WaitForChild("Main"):WaitForChild("HolderFrame"):WaitForChild("ContainerFrame")
local npcDetailFrame = containerFrame:WaitForChild("NPCDetailFrame")
local upgradeX1Button = npcDetailFrame:WaitForChild("UpgradeX1")
local upgradeX5Button = npcDetailFrame:WaitForChild("UpgradeX5")
local upgradeMaxButton = npcDetailFrame:WaitForChild("UpgradeMax")

local EmployeeUpgradeController = {}

local UPGRADE_AMOUNT = {
	X1 = "x1",
	X5 = "x5",
	MAX = "Max",
}

local UPGRADE_INTERVAL = 0.5
local debounce = false

local function OnButtonClicked(upgradeAmount: string)
	if debounce == true then
		return
	end
	local employeeUUID = npcDetailFrame:GetAttribute("ActiveUUID")
	if employeeUUID == nil or employeeUUID == "" then
		return
	end

	debounce = true
	RS.Remotes.BaseEvents.UpgradeEmployee:FireServer(employeeUUID, upgradeAmount)
	task.wait(UPGRADE_INTERVAL)
	debounce = false
end

local function UpdatePrices()
	local employeeUUID = npcDetailFrame:GetAttribute("ActiveUUID")
	if not employeeUUID or employeeUUID == "" then
		return
	end

	local npcRecord = ClientNPCStore.GetRecord(employeeUUID)
	if not npcRecord then
		return
	end

	local currentLevel = npcRecord.Level
	local npcIndex = npcRecord.Index
	local rarity = npcRecord.Rarity
	local leaderstats = player:FindFirstChild("leaderstats")
	local playerMoney = leaderstats and leaderstats:FindFirstChild("Cash") and leaderstats.Cash.Value or 0

	local levelsUntilMax = npcDataUtil.MAX_LEVEL_UPGRADE - tonumber(currentLevel)

	local x1UpgradePrice = npcDataUtil.GetUpgradeCost(npcIndex, rarity, currentLevel, "x1")
	local x5UpgradePrice, levelBoughtx5 = npcDataUtil.GetUpgradeCost(npcIndex, rarity, currentLevel, "x5")
	local maxUpgradePrice, levelBoughtMax =
		npcDataUtil.GetUpgradeCost(npcIndex, rarity, currentLevel, "Max", playerMoney)

	--formatted price to string and use suffix
	x1UpgradePrice = TextFormatter.FormatNumber(x1UpgradePrice)
	x5UpgradePrice = TextFormatter.FormatNumber(x5UpgradePrice)
	maxUpgradePrice = TextFormatter.FormatNumber(maxUpgradePrice)

	--Set texts on upgrade buttons
	if levelsUntilMax > 0 then
		upgradeX1Button.Text = "x1: $" .. x1UpgradePrice

		if levelBoughtx5 > 0 then
			upgradeX5Button.Text = "x" .. levelBoughtx5 .. ": $" .. x5UpgradePrice
		else
			upgradeX5Button.Text = "MAXED!"
		end

		if levelBoughtMax > 0 then
			upgradeMaxButton.Text = "x" .. levelBoughtMax .. ": $" .. maxUpgradePrice
		else
			upgradeMaxButton.Text = "MAXED!"
		end
	else
		upgradeX1Button.Text = "MAXED!"
		upgradeX5Button.Text = "MAXED!"
		upgradeMaxButton.Text = "MAXED!"
	end
end

-- If the user selects a different NPC
npcDetailFrame:GetAttributeChangedSignal("ActiveUUID"):Connect(UpdatePrices)

-- If the currently selected NPC gets upgraded from the server
ClientNPCStore.RecordUpdated.Event:Connect(function(uuid)
	if npcDetailFrame:GetAttribute("ActiveUUID") == uuid then
		UpdatePrices()
	end
end)

-- If player money changes, update max affordable prices
task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats", 5)
	if leaderstats then
		local cash = leaderstats:WaitForChild("Cash", 5)
		if cash then
			cash.Changed:Connect(function()
				-- Only update if panel is open (has ActiveUUID)
				if npcDetailFrame:GetAttribute("ActiveUUID") ~= "" then
					UpdatePrices()
				end
			end)
		end
	end
end)

upgradeX1Button.MouseButton1Click:Connect(function()
	OnButtonClicked(UPGRADE_AMOUNT.X1)
end)

upgradeX5Button.MouseButton1Click:Connect(function()
	OnButtonClicked(UPGRADE_AMOUNT.X5)
end)

upgradeMaxButton.MouseButton1Click:Connect(function()
	OnButtonClicked(UPGRADE_AMOUNT.MAX)
end)

return EmployeeUpgradeController
