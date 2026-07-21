--SERVICES
local PhysicsService = game:GetService("PhysicsService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local NPCFolder = workspace.NPC

local characterGroup = "Character"

PhysicsService:RegisterCollisionGroup(characterGroup)

--Set NPC group can't collide each other
PhysicsService:CollisionGroupSetCollidable(characterGroup, characterGroup, false)

local function SetupCharacter(object)
	for _, child in pairs(object:GetDescendants()) do
		if child:IsA("Part") or child:IsA("MeshPart") then
			child.CollisionGroup = characterGroup
		end
	end
end

local function OnPlayerAdded(player: Player)
	player.CharacterAdded:Connect(SetupCharacter)
end

CollectionService:GetInstanceAddedSignal("NPC"):Connect(SetupCharacter)

Players.PlayerAdded:Connect(OnPlayerAdded)