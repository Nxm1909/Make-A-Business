--SERVICES
local PhysicsService = game:GetService("PhysicsService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local characterGroup = "Character"

PhysicsService:RegisterCollisionGroup(characterGroup)

--Set NPC group can't collide each other
PhysicsService:CollisionGroupSetCollidable(characterGroup, characterGroup, false)
local function AssignCollisionToChild(child)
	if child:IsA("BasePart") then
		child.CollisionGroup = characterGroup
	end
end

local function SetupCharacter(object)
	for _, child in pairs(object:GetDescendants()) do
		if child:IsA("Part") or child:IsA("MeshPart") then
			AssignCollisionToChild(child)
		end
	end
	--In case some parts are being loaded late
	object.DescendantAdded:Connect(AssignCollisionToChild)
end

Players.PlayerAdded:Connect(function(player: Player)
	player.CharacterAdded:Connect(SetupCharacter)
end)

CollectionService:GetInstanceAddedSignal("NPC"):Connect(SetupCharacter)

--Handle existed NPC--
for _, npc in pairs(CollectionService:GetTagged("NPC")) do
	SetupCharacter(npc)
end
