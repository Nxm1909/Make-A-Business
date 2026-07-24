--SERVICES--
local ProximityPromptService = game:GetService("ProximityPromptService")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

--DATA--
local NPCData = require(ServerStorage.Data.NPCData)

--UTILS--
local NPCUtils = require(ServerStorage.Data.NPCUtils)

local HireNPC = {}

function PromptTriggered(triggeredPrompt, playerTriggered: Player)
	if triggeredPrompt.Name == "HireNPC" then
		local NPCModel = triggeredPrompt.Parent.Parent
		if NPCModel:IsA("Model") then
			local NPCIndex = NPCModel:GetAttribute("Index")
			local pickedNPCData = NPCUtils.GetDataByIndex(NPCIndex)
			if not pickedNPCData then
				warn("Can't find index of the npc: " .. NPCIndex)
				return
			end
			RS.Remotes.HireNPC.ActiveHireNPCUI:FireClient(playerTriggered, pickedNPCData)
		end
	end
end

ProximityPromptService.PromptTriggered:Connect(PromptTriggered)

return HireNPC
