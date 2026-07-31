--!strict
--SERVICES
local RS = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")

--DATA--
local NPCData = require(RS.Shared.Data.NPCData)
local NPCDataUtil = require(RS.Shared.Utils.NPCUtils)

--FOLDER
local animFolder = RS.Animations
local Routes = require(ServerStorage.Data.NPCRoutes)

export type NPC = {
	Model: Model,
	Humanoid: Humanoid,
	Animator: Animator,
	StartNode: Part,
	CurrentNode: Part,
	State: string,
	Animations: { [string]: AnimationTrack },
	CurrentAnimName: string,

	--Methods
	PlayAnim: (self: NPC, animName: string) -> (),
	SetState: (self: NPC, newState: string) -> (),
	Start: (self: NPC) -> (),
	--CleanUP
}

local NPC = {}

NPC.__index = NPC

--DEFINES STATES
local STATES = {
	SPAWNING = "Spawning",
	WALKING = "Walking",
	IDLE = "Idle",
	DESPAWNING = "Despawning",
}

--DEFINES ANIMATIONS
local ANIMATIONS = {
	R6 = {
		WALK = animFolder.R6.Walk,
		IDLE = animFolder.R6.Idle5,
	},
	R15 = {
		WALK = animFolder.R15.Walk,
	},
}

--Each npc spawns with specific route
function NPC.new(model, startNode)
	local self = setmetatable({}, NPC)
	self.Model = model
	self.Data = NPCDataUtil.GetDataByIndexAndRarity(model:GetAttribute("Index"), model:GetAttribute("Rarity"))
	CollectionService:AddTag(self.Model, "NPC")
	self.Humanoid = model:WaitForChild("Humanoid")
	self.Humanoid.WalkSpeed = 8
	self.Animator = self.Humanoid:WaitForChild("Animator")

	--DUONG DI
	self.StartNode = startNode
	self.CurrentNode = startNode
	self.State = STATES.SPAWNING

	self.Animations = {}
	local rigType = self.Humanoid.RigType == Enum.HumanoidRigType.R15 and "R15" or "R6"
	for name, animObject in pairs(ANIMATIONS[rigType]) do
		self.Animations[name] = self.Animator:LoadAnimation(animObject)
	end

	return self
end

--function to run animations smartly
function NPC:PlayAnim(animName: string)
	if self.CurrentAnimName == animName then
		return
	end
	self.CurrentAnimName = animName

	--STOP ALL ANIMATIONS
	for name, track in pairs(self.Animations) do
		if name ~= animName and track.IsPlaying then
			track:Stop(0.2)
		end
	end

	if self.Animations[animName] then
		self.Animations[animName]:Play()
	end
end

function NPC:SetState(newState: string)
	if self.State == newState then
		return
	end

	self.State = newState

	if newState == STATES.WALKING then
		self:PlayAnim("WALK")
	elseif newState == STATES.IDLE then
		self:PlayAnim("IDLE")
	end
end

function NPC:CleanUp()
	self:SetState(STATES.DESPAWNING)

	--Turn of animations of npc
	for _, track in pairs(self.Animations) do
		track:Stop()
	end

	self.Model.Parent = nil

	task.defer(function()
		self.Model:Destroy()
	end)
end

function NPC:Start()
	self:SetState(STATES.WALKING)

	task.spawn(function()
		while Routes.EndNode[self.CurrentNode] ~= true do
			--Them condition nay vi co the co script khac destroy npc
			if self.State == STATES.DESPAWNING or not self.Model or not self.Model.Parent then
				break
			end

			local possibleNextNodes = Routes.RoutePaths[self.CurrentNode]
			local nextNode = possibleNextNodes[math.random(1, #possibleNextNodes)]

			if self.State ~= STATES.WALKING then
				task.wait(1)
				self:SetState(STATES.WALKING)
				continue
			end

			self.Humanoid:MoveTo(nextNode.Position)

			self.Humanoid.MoveToFinished:Wait()

			self.CurrentNode = nextNode
			task.wait()
		end

		if self.State ~= STATES.DESPAWNING then
			self:CleanUp()
		end
	end)
end

return NPC
