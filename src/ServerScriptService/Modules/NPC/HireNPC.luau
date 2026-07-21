--SERVICES--
local ProximityPromptService = game:GetService("ProximityPromptService")
local RS = game:GetService("ReplicatedStorage")

local HireNPC = {}

function PromptTriggered(triggeredPrompt, playerTriggered: Player)
	if triggeredPrompt.Name == "HireNPC" then
		print(playerTriggered.Name)
	end
end

ProximityPromptService.PromptTriggered:Connect(PromptTriggered)

return HireNPC