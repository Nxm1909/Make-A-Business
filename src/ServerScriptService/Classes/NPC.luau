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
local PoolManager = require(RS.Shared.Utils.PoolManager)

export type NPC = {
	Model: Model,
	Humanoid: Humanoid,
	Animator: Animator,
	StartNode: Part,
	CurrentNode: Part,
	State: string,
	Animations: { [string]: AnimationTrack },
	CurrentAnimName: string,
	OnDespawn: ((NPC) -> ())?,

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
-- Khởi tạo 1 lần duy nhất khi tạo mới NPC
function NPC.new(model)
	local self = setmetatable({}, NPC)
	self.Model = model
	self.Data = NPCDataUtil.GetDataByIndexAndRarity(model:GetAttribute("Index"), model:GetAttribute("Rarity"))
	CollectionService:AddTag(self.Model, "NPC")
	self.Humanoid = model:WaitForChild("Humanoid")
	self.Animator = self.Humanoid:WaitForChild("Animator")

	self.Animations = {}
	local rigType = self.Humanoid.RigType == Enum.HumanoidRigType.R15 and "R15" or "R6"
	for name, animObject in pairs(ANIMATIONS[rigType]) do
		self.Animations[name] = self.Animator:LoadAnimation(animObject)
	end

	return self
end

-- Chạy mỗi lần NPC được lấy ra từ Pool (tái sử dụng)
function NPC:Reset(startNode)
	self.Humanoid.WalkSpeed = 8

	-- Đảm bảo NPC không bị khóa cứng (do lúc trước làm việc ở bàn bị Anchor)
	local hrp = self.Model:FindFirstChild("HumanoidRootPart") :: BasePart
	if hrp then
		hrp.Anchored = false
		-- Set NetworkOwner về Server để tránh bị Client giành quyền giật lag
		if hrp:CanSetNetworkOwnership() then
			hrp:SetNetworkOwner(nil)
		end
	end

	--DUONG DI
	self.StartNode = startNode
	self.CurrentNode = startNode
	self.State = STATES.SPAWNING
	self.CurrentAnimName = nil
	self.OnDespawn = nil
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

	if self.OnDespawn then
		self.OnDespawn(self)
	end

	-- Trả về Pool thay vì Destroy
	PoolManager.Release(self.Model.Name, self)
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

			local reached = false
			local targetPos = nextNode.Position
			self.Humanoid:MoveTo(targetPos)

			local t = 0
			while self.State ~= STATES.DESPAWNING and self.Model and self.Model.Parent do
				task.wait(0.1)
				t += 0.1

				local currentPos = self.Model:GetPivot().Position
				local dist = (Vector3.new(currentPos.X, 0, currentPos.Z) - Vector3.new(targetPos.X, 0, targetPos.Z)).Magnitude

				-- Đã tới nơi (chỉ xét trục ngang X,Z) -> đi tiếp luôn, không chờ MoveToFinished
				if dist < 3 then
					reached = true
					break
				end

				-- Nếu quá 8 giây mà chưa tới (bị vướng thật sự) -> dịch chuyển qua luôn
				if t >= 8 then
					self.Model:PivotTo(nextNode.CFrame + Vector3.new(0, 3, 0))
					reached = true
					break
				end
			end

			self.CurrentNode = nextNode
			task.wait()
		end

		if self.State ~= STATES.DESPAWNING then
			self:CleanUp()
		end
	end)
end

return NPC
