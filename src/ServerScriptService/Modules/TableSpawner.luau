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

	print(centerCFrame)
	print(modelSize)
end

-- Thêm tham số playEffect (mặc định là có hiệu ứng nếu không truyền gì)
function TableSpawner.SpawnTable(spawnLocation: Part, tableModel: Model, baseModel: Model, playEffect: boolean?)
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

	-- Nếu bạn truyền playEffect = false (Ví dụ lúc load Base cũ khi vừa vào game)
	if playEffect == false then
		tableModel:PivotTo(targetCFrame)
		tableModel.Parent = tableHolder
		return -- Dừng lại ở đây, không chạy hiệu ứng rơi nữa
	end

	-- ==========================================
	-- CHẠY HIỆU ỨNG RƠI (BÀN MUA MỚI)
	-- ==========================================

	-- 2. Vị trí xuất phát (Bay cao 15 stud, xoay 60 độ)
	local startCFrame = targetCFrame * CFrame.new(0, 2, 0) * CFrame.Angles(0, math.rad(60), 0)

	-- Đặt bàn trên không trung và cho hiện ra trong game
	tableModel:PivotTo(startCFrame)
	tableModel.Parent = tableHolder

	--Confetti effect
	TableSpawner.BoxExplosionEffect(tableModel)
	-- 3. Tạo biến ảo CFrameValue để Tween kéo
	local cframeValue = Instance.new("CFrameValue")
	cframeValue.Value = startCFrame

	-- Buộc cái bàn đi theo biến ảo
	local connection = cframeValue.Changed:Connect(function(newCFrame)
		tableModel:PivotTo(newCFrame)
	end)

	-- 4. Thông số hiệu ứng nảy lún tún
	local tweenInfo = TweenInfo.new(0.8, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)

	-- 5. Bắt đầu rớt!
	local tween = TweenService:Create(cframeValue, tweenInfo, { Value = targetCFrame })
	tween:Play()

	-- 6. Dọn dẹp sạch sẽ sau khi rớt xong
	tween.Completed:Connect(function()
		connection:Disconnect()
		cframeValue:Destroy()
	end)
end

return TableSpawner
