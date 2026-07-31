--SERVICES--
local ProximityPromptService = game:GetService("ProximityPromptService")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--DATA--
local NPCData = require(RS.Shared.Data.NPCData)
local DataManager = require(ServerScriptService.Data.DataManager)

--MDDULES--
local NPCManager = require(script.Parent.NPCManager)
local NPCClass = require(ServerScriptService.Classes.NPC)
local InventoryService = require(ServerScriptService.Modules.InventoryService)

--TYPES--
type NPC = NPCClass.NPC

--UTILS--
local NPCUtils = require(RS.Shared.Utils.NPCUtils)

local HireNPC = {}

local function ConfirmHire(player: Player, npcModel: Model)
	--VERIFY: isNPC inside the array, distance to player, isEnoughMoney,--
	--Neu du thi tru tien, destroy npc, xoa khoi trong array, 2 cai nay thi lam them mot ham bo sung
	--Them vao trong inventory
	--TODO: neu npc bi delete ma UI van con thi dong UI luon --
	if not npcModel or not npcModel.Parent then
		warn("Npc is not existed, probably despawned")
		return
	end

	local npcObject = NPCManager.GetObjectByModel(npcModel)
	if not npcObject then
		warn("NPCObject is not exist")
		return
	end

	local isActive = table.find(NPCManager.ActiveNPCs, npcObject)
	if not isActive then
		warn("NPC is not in the active list")
		return
	end

	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") or not npcModel:FindFirstChild("HumanoidRootPart") then
		return
	end

	local distance = (char.HumanoidRootPart.Position - npcModel.HumanoidRootPart.Position).Magnitude
	if distance > 30 then
		warn("Too far away")
		return
	end

	-------------------------------------------------
	--				MAIN HANDLING				--
	-------------------------------------------------

	local leaderstats = player:FindFirstChild("leaderstats")
	local moneyStat = leaderstats:FindFirstChild("Cash")
	if not moneyStat then
		warn("Money stat is not loaded yet")
		return
	end
	local playerMoney = moneyStat.Value
	local selectedNPCData = npcObject.Data
	local npcPrice = selectedNPCData.Cost

	if playerMoney >= npcPrice then
		DataManager.SubtractCash(player, npcPrice)
		--Add NPC to player's inventory
		InventoryService.AddNPC(player, npcModel:GetAttribute("Index"), npcModel:GetAttribute("Rarity"))
		--Delete npc by using method in object--
		npcObject:CleanUp()
	else
		--TODO: announce that player doesn't have enough money--
		print("You don't have enough money")
	end
end

local function PromptTriggered(triggeredPrompt, playerTriggered: Player)
	if triggeredPrompt.Name == "HireNPC" then
		local NPCModel = triggeredPrompt:FindFirstAncestorOfClass("Model")
		if NPCModel and NPCModel:IsA("Model") then
			local NPCIndex = NPCModel:GetAttribute("Index")
			local NPCRarity = NPCModel:GetAttribute("Rarity")
			local pickedNPCData = NPCUtils.GetDataByIndexAndRarity(NPCIndex, NPCRarity)
			if not pickedNPCData then
				warn("Can't find index of the npc: " .. NPCIndex)
				return
			end
			RS.Remotes.HireNPC.ActiveHireNPCUI:FireClient(playerTriggered, pickedNPCData, NPCModel)
		end
	end
end

ProximityPromptService.PromptTriggered:Connect(PromptTriggered)
RS.Remotes.HireNPC.RequestConfirmHire.OnServerEvent:Connect(ConfirmHire)
return HireNPC
