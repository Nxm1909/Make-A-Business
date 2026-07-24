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
function HireNPCUI.HandleYesButton()
	print("Player pressed yes")
end

function HireNPCUI.HandleNoButton()
	if HireUI.Enabled then
		HireUI.Enabled = false
	end
end

function HireNPCUI.Main(NPCData)
	if HireUI then
		--SYNC RECEIVED NPC DATA TO HIREUI--
		HireUI.Enabled = true
	end
	print(NPCData)

	local containerFrame = HireUI.HolderFrame:WaitForChild("ContainerFrame")
	local yesButton = containerFrame:WaitForChild("YesButton")
	local noButton = containerFrame:WaitForChild("NoButton")

	yesButton.MouseButton1Click:Connect(HireNPCUI.HandleYesButton)
	noButton.MouseButton1Click:Connect(HireNPCUI.HandleNoButton)

	local detailFrame = containerFrame:WaitForChild("Details")
	local powerText = detailFrame:WaitForChild("PowerText")
	local cooldownText = detailFrame:WaitForChild("CooldownText")
	powerText.Text = NPCData.Power
	cooldownText.Text = NPCData.Cooldown
end

--GET EVENTS--
RemotesFolder.HireNPC.ActiveHireNPCUI.OnClientEvent:Connect(HireNPCUI.Main)

return HireNPCUI
