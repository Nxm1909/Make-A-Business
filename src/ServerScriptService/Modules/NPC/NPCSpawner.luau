--SERIVCES--
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")

--MODULES--
local NPCRoutes = require(ServerStorage.Data.NPCRoutes)

--DATA--
local NPCData = require(ServerStorage.Data.NPCData)
local NPCRoutes = require(ServerStorage.Data.NPCRoutes)
local NPCClass = require(ServerScriptService.Classes.NPC)

local NPCSpawner = {}

local rarity = NPCData.Rarity

local totalWeight = 0
for _,item in pairs(rarity) do
	totalWeight += item.rarity
end

function NPCSpawner.PickRarity()
	local randomValue = math.random() * totalWeight
	
	local cumulativeWeight = 0
	for _, item in pairs(rarity) do
		cumulativeWeight += item.rarity
		if randomValue <= cumulativeWeight then
			return item.name
		end
	end
end

function NPCSpawner.GetNPC()
	local pickedRarity = NPCSpawner.PickRarity()
	
	local NPCs = NPCData[pickedRarity]
	if not NPCs then
		warn("Can't find npc data")
		return nil
	end
	local totalRarityWeight = 0
	for _, npc in pairs(NPCs) do
		totalRarityWeight += npc.Chance
	end
	
	local randomValue = math.random() * totalRarityWeight
	local cumulativeWeight = 0
	for key, npc in pairs(NPCs) do
		cumulativeWeight += npc.Chance
		if randomValue <= cumulativeWeight then
			return key, npc
		end
	end
end

function NPCSpawner.GetModel(modelName: string)
	local model = ServerStorage.Models.NPC:FindFirstChild(modelName)
	if not model then
		warn("Can't find npc model of name: " .. modelName)
		return
	end
	return model
end

function NPCSpawner.SpawnNPC()
	local npcKey, npcValue = NPCSpawner.GetNPC()
	if not npcKey and not npcValue then
		warn("No value")
		return
	end
	
	--GET SPAWN LOCATION
	local startNode = NPCRoutes.StartNode
	local spawnPart = startNode[math.random(1, #startNode)]
	
	local modelName = npcValue.Model
	local npcModel = NPCSpawner.GetModel(modelName)
	
	local npc = npcModel:Clone()
	npc.Parent = workspace.NPC
	npc:PivotTo(spawnPart.CFrame)
	
	--SET ATTRIBUTES TO MODEL--
	npc:SetAttribute("Name", npcValue.Name)
	npc:SetAttribute("Rarity", npcValue.Rarity)
	npc:SetAttribute("Index", npcKey)
	
	--ASSIGN CLASS TO MODEL
	local npcObject = NPCClass.new(npc, spawnPart)
	npcObject:Start()
	
	return npcObject
end

return NPCSpawner
