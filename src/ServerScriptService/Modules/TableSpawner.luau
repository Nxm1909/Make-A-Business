--!strict
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local TableSpawner = {}

function TableSpawner.SparkleEffect(targetPart: BasePart)
	local sparkleEffect = RS.Components.Particles.Confetti
	if not sparkleEffect then
		return
	end

	local newVFX = sparkleEffect:Clone()
	newVFX.Parent = targetPart
	newVFX.CFrame = targetPart.CFrame * CFrame.new(0, 3, 0)

	for _, particle in newVFX:GetChildren() do
		if particle:IsA("ParticleEmitter") then
			particle:Emit(99)
		end
	end

	Debris:AddItem(newVFX, 1.5)
end

function TableSpawner.BoxExplosionEffect(setupModel: Model)
	local centerCFrame, modelSize = setupModel:GetBoundingBox()
end

-- Thêm tham số playEffect (mặc định là có hiệu ứng nếu không truyền gì)
function TableSpawner.SpawnTable(spawnLocation: Part, tableModel: Model, baseModel: Model)
	local tableHolder = baseModel:FindFirstChild("Tables")

	--Them attribute cho Setup Model

	local slotNum = spawnLocation:GetAttribute("Slot") or spawnLocation.Name
	tableModel:SetAttribute("SlotNumber", tonumber(slotNum))

	-- Tìm Index chuẩn của Bàn để lưu vào Attribute (Ví dụ "Basic" thay vì "Basic Setup")
	local SetupData = require(RS.Shared.Data.SetupData)
	local setupIndex = tableModel.Name
	for idx, info in pairs(SetupData) do
		if info.Name == tableModel.Name or idx == tableModel.Name then
			setupIndex = idx
			break
		end
	end
	tableModel:SetAttribute("SetupName", setupIndex)
	-- 1. Tính toán đích đến cuối cùng
	local targetCFrame = spawnLocation.CFrame * CFrame.Angles(0, math.rad(-90), 0)

	tableModel:PivotTo(targetCFrame)
	tableModel.Parent = tableHolder
	--Fire event ve client the hien thi spawn effect
	return tableModel
end

return TableSpawner
