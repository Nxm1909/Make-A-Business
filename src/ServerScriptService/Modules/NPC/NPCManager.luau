--SERVICES--
local ServerScriptService = game:GetService("ServerScriptService")

--MODULES--
local NPCSpawner = require(ServerScriptService.Modules.NPC.NPCSpawner)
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

--CONDITIONS--
function NPCManager.ShouldSpawn()
	return #NPCManager.ActiveNPCs < NPCManager.Config.MinNPC
end

function NPCManager.CanSpawn()
	return #NPCManager.ActiveNPCs < NPCManager.Config.MaxNPC
end

--METHODS--
function NPCManager.RegisterNPCToTable(npcObject: NPC)
	table.insert(NPCManager.ActiveNPCs, npcObject)
	local npcModel = npcObject.Model
	
	npcModel.Destroying:Connect(function()
		local npcInTable = table.find(NPCManager.ActiveNPCs, npcObject)
		if npcInTable then
			table.remove(NPCManager.ActiveNPCs, npcInTable)
		end
	end)
end


function NPCManager.SpawnLoop()
	while true do
		if NPCManager.ShouldSpawn() then 
			-- Spawn cho tới khi đủ MinNPC
			while NPCManager.CanSpawn() and NPCManager.ShouldSpawn() do
				local npcObject = NPCSpawner.SpawnNPC()
				NPCManager.RegisterNPCToTable(npcObject)
				print(#NPCManager.ActiveNPCs)
				task.wait(NPCManager.Config.SpawnInterval)
			end
		end
		task.wait(0.1) -- Mỗi giây check 1 lần xem có cần spawn thêm không
	end
end

task.spawn(function()
	NPCManager.SpawnLoop()
end)

return NPCManager
