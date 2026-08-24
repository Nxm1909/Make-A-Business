--SERIVCES--
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")

--MODULES--
local NPCRoutes = require(ServerStorage.Data.NPCRoutes)

--DATA--
local NPCData = require(RS.Shared.Data.NPCData)
local NPCRoutes = require(ServerStorage.Data.NPCRoutes)
local NPCClass = require(ServerScriptService.Classes.NPC)
local PoolManager = require(RS.Shared.Utils.PoolManager)

local NPCSpawner = {}

-- Đăng ký Pool cho tất cả NPC Models có sẵn
-- (Bạn có thể tinh chỉnh prewarm size = 5 hoặc số khác tùy độ hiếm)
for _, model in ipairs(ServerStorage.Models.NPC:GetChildren()) do
	PoolManager.RegisterPool(model.Name, NPCClass, model, 2)
end

local rarity = NPCData.Rarity

local totalWeight = 0
for _, item in pairs(rarity) do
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
	
	-- Sử dụng PoolManager thay vì Clone() và NPCClass.new()
	local npcObject = PoolManager.Get(modelName, spawnPart)
	local npc = npcObject.Model
	
	-- Set PrimaryPart / Pivot
	local primaryPart = npc:FindFirstChild("HumanoidRootPart") or npc:FindFirstChild("Torso")
	if primaryPart then
		npc.PrimaryPart = primaryPart
	end
	
	npc.Parent = workspace.NPC
	npc:PivotTo(spawnPart.CFrame)
	
	--NPC TAG BILLBOARD--
	local npcModelHead = npc:FindFirstChild("Head")
	local targetParent = npcModelHead or npc
	
	-- TODO: Kiểm tra xem con NPC lấy từ Pool này đã có Tag chưa để khỏi bị gắn đè 2, 3 cái Tag!
	if not targetParent:FindFirstChild("NPCTag") then
		local templateTag = ServerStorage.Assets.UI.NPCTag
		if templateTag then
			local newTag = templateTag:Clone()
			newTag.Name = "NPCTag" -- Đổi tên để dễ check
			newTag.a_Name.Text = npcValue.Model
			newTag.b_Rarity.Text = npcValue.Rarity
			newTag.c_Frame.Cooldown.Text = npcValue.Cooldown
			newTag.c_Frame.Money.Text = npcValue.Power
			newTag.d_Cost.Text = npcValue.Cost
			newTag.Parent = targetParent
		end
	end

	--SET ATTRIBUTES TO MODEL--
	npc:SetAttribute("Name", npcValue.Name)
	npc:SetAttribute("Rarity", npcValue.Rarity)
	npc:SetAttribute("Index", npcKey)
	
	-- CHỈ ĐỊNH DỮ LIỆU ĐỘNG CHO NPC VỪA RÚT TỪ POOL
	npcObject.Data = npcValue

	-- Bắt đầu vòng đời AI
	npcObject:Start()

	return npcObject
end

return NPCSpawner
