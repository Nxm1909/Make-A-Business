--SERVICES--
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

--REMOTES--
local RemotesFolder = RS:WaitForChild("Remotes")

local Player = Players.LocalPlayer
local PlayerGUI = Player:WaitForChild("PlayerGui")
local HireUI = PlayerGUI:WaitForChild("HireUI")
local containerFrame = HireUI.HolderFrame:WaitForChild("ContainerFrame")
local yesButton = containerFrame:WaitForChild("YesButton")
local noButton = containerFrame:WaitForChild("NoButton")

local HireNPCUI = {}
--Variable
--NPC model for displaying
HireNPCUI.NPCModel = nil

--METHODS--
function HireNPCUI.HandleYesButton()
	RS.Remotes.HireNPC.RequestConfirmHire:FireServer(HireNPCUI.NPCModel)
	--Reset npcModel of module
	HireNPCUI.NPCModel = nil
	HireUI.Enabled = false
end

function HireNPCUI.HandleNoButton()
	if HireUI.Enabled then
		HireNPCUI.NPCModel = nil
		HireUI.Enabled = false
	end
end

function HireNPCUI.Main(NPCData, NPCModel)
	if HireUI then
		--SYNC RECEIVED NPC DATA TO HIREUI--
		HireUI.Enabled = true
	end

	HireNPCUI.NPCModel = NPCModel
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

yesButton.MouseButton1Click:Connect(function()
	HireNPCUI.HandleYesButton()
end)
noButton.MouseButton1Click:Connect(HireNPCUI.HandleNoButton)

return HireNPCUI
