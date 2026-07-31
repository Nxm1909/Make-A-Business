--SERVICES--
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

--REMOTES--
local RemotesFolder = RS:WaitForChild("Remotes")

local Player = Players.LocalPlayer
local PlayerGUI = Player:WaitForChild("PlayerGui")
local HireUI = PlayerGUI:WaitForChild("HireUI")

local HireNPCUI = {}

--METHODS--
function HireNPCUI.HandleYesButton(npcModel: Model)
	RS.Remotes.HireNPC.RequestConfirmHire:FireServer(npcModel)
	HireUI.Enabled = false
end

function HireNPCUI.HandleNoButton()
	if HireUI.Enabled then
		HireUI.Enabled = false
	end
end

function HireNPCUI.Main(NPCData, NPCModel)
	if HireUI then
		--SYNC RECEIVED NPC DATA TO HIREUI--
		HireUI.Enabled = true
	end

	local containerFrame = HireUI.HolderFrame:WaitForChild("ContainerFrame")
	local yesButton = containerFrame:WaitForChild("YesButton")
	local noButton = containerFrame:WaitForChild("NoButton")

	yesButton.MouseButton1Click:Connect(function()
		HireNPCUI.HandleYesButton(NPCModel)
	end)
	noButton.MouseButton1Click:Connect(HireNPCUI.HandleNoButton)

	local detailFrame = containerFrame:WaitForChild("Details")
	local powerText = detailFrame:WaitForChild("PowerText")
	local cooldownText = detailFrame:WaitForChild("CooldownText")
	local npcCost = detailFrame:WaitForChild("Cost")
	powerText.Text = NPCData.Power
	cooldownText.Text = NPCData.Cooldown
	npcCost.Text = NPCData.Cost
end

--GET EVENTS--
RemotesFolder.HireNPC.ActiveHireNPCUI.OnClientEvent:Connect(HireNPCUI.Main)

return HireNPCUI
