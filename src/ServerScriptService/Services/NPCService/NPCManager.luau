--SERVICES--
local ServerScriptService = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")

--MODULES--
local NPCSpawner = require(ServerScriptService.Services.NPCService.NPCSpawner)
local NPCClass = require(ServerScriptService.Classes.NPC)

--TYPES--
type NPC = NPCClass.NPC

local NPCManager = {}

NPCManager.Config = {
	MaxNPC = 50,
	MinNPC = 30,
	SpawnInterval = 0.5,
}

NPCManager.ActiveNPCs = {}
--Array lưu object dưới model--
NPCManager.ModelToObjectMap = {}

--CONDITIONS--
function NPCManager.ShouldSpawn()
	return #NPCManager.ActiveNPCs < NPCManager.Config.MinNPC
end

function NPCManager.CanSpawn()
	return #NPCManager.ActiveNPCs < NPCManager.Config.MaxNPC
end

--METHODS--
function NPCManager.UnregisterNPC(npcObject: NPC)
	local npcInTable = table.find(NPCManager.ActiveNPCs, npcObject)
	if npcInTable then
		table.remove(NPCManager.ActiveNPCs, npcInTable)
	end
	NPCManager.ModelToObjectMap[npcObject.Model] = nil
end

function NPCManager.RegisterNPCToTable(npcObject: NPC)
	table.insert(NPCManager.ActiveNPCs, npcObject)
	NPCManager.ModelToObjectMap[npcObject.Model] = npcObject

	npcObject.OnDespawn = function()
		NPCManager.UnregisterNPC(npcObject)
	end
end
--UI HANDLING--
function NPCManager.AttachProximityPrompt(npcObject: NPC)
	local npcModel = npcObject.Model
	local targetPart = npcModel:FindFirstChild("HumanoidRootPart") or npcModel
	
	if not targetPart:FindFirstChild("HireNPC") then
		local prox = Instance.new("ProximityPrompt")
		prox.Name = "HireNPC"
		prox.ObjectText = "HireNPC"
		prox.RequiresLineOfSight = false
		prox.MaxActivationDistance = 6
		prox.Parent = targetPart
	end
end

function NPCManager.SpawnLoop()
	while true do
		if NPCManager.ShouldSpawn() then
			-- Spawn cho tới khi đủ MinNPC
			while NPCManager.CanSpawn() and NPCManager.ShouldSpawn() do
				local npcObject = NPCSpawner.SpawnNPC()
				--Attach proximity prompt for handling buy--
				NPCManager.AttachProximityPrompt(npcObject)

				NPCManager.RegisterNPCToTable(npcObject)
				task.wait(NPCManager.Config.SpawnInterval)
			end
		end
		task.wait(1) -- Mỗi giây check 1 lần xem có cần spawn thêm không
	end
end

function NPCManager.GetObjectByModel(npcModel: Model): NPC?
	return NPCManager.ModelToObjectMap[npcModel]
end

task.spawn(function()
	NPCManager.SpawnLoop()
end)

return NPCManager
