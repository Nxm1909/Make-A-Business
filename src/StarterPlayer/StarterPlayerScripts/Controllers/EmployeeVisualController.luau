local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

--FOLDERS
local RemotesFolder = ReplicatedStorage.Remotes

--ASSETS REFERENCES
local employeeMoneyBarTemplate = ReplicatedStorage.Assets.UI.EmployeeMoneyBar

--SHARED MONEY BAR CONFIG--
local MONEY_BAR_UP_SCALED = 1.1
local MONEY_BAR_NORMAL_SCALED = 1
local MONEY_BAR_POP_DURATION = 0.1

--LOCAL VAR--
local Player = Players.LocalPlayer
local PlayerGui = Player.PlayerGui

local EmployeeVisualController = {}

--EFFECTS FUNCTIONS--
local function StartMoneyBarProgress(moneyBarGui: GuiObject, progressInterval: number)
	local mainFrame = moneyBarGui.Frame
	local moneyBarBg = mainFrame:WaitForChild("MoneyBarBg")
	local clippingFrame = moneyBarBg:FindFirstChild("ClippingFrame")
	local uiScale = mainFrame:FindFirstChild("UIScale")

	local progressTweenInfo = TweenInfo.new(progressInterval, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local popOutInfo = TweenInfo.new(MONEY_BAR_POP_DURATION / 2.0, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local popInInfo = TweenInfo.new(MONEY_BAR_POP_DURATION / 2.0, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	local progressTween = TweenService:Create(clippingFrame, progressTweenInfo, { Size = UDim2.new(1, 0, 1, 0) })
	local popOutTween = TweenService:Create(uiScale, popOutInfo, { Scale = MONEY_BAR_UP_SCALED })
	local popInTween = TweenService:Create(uiScale, popInInfo, { Scale = MONEY_BAR_NORMAL_SCALED })

	task.spawn(function()
		while moneyBarGui.Parent do
			--Reset clippingFrame
			clippingFrame.Size = UDim2.new(0, 0, 1, 0)
			progressTween:Play()
			progressTween.Completed:Wait()

			if not moneyBarGui.Parent then
				break
			end

			--Fire particles
			for _, object in mainFrame:GetDescendants() do
				if object:IsA("Configuration") and object:HasTag("Emitter2D") then
					local emitEvent = object:FindFirstChild("Emit")
					if emitEvent:IsA("BindableEvent") then
						emitEvent:Fire(20)
					end
				end
			end

			popOutTween:Play()
			popOutTween.Completed:Wait()
			popInTween:Play()
			task.wait()
		end
	end)
end

--When model got removed
local function StopMoneyBarProgress(moneyBarGui)
	moneyBarGui:Destroy()
end

local function SetupEmployeeMoneyBar(employeeModel: Model)
	local employeeCooldown = employeeModel:GetAttribute("Cooldown")
	if not employeeCooldown then
		employeeModel:GetAttributeChangedSignal("Cooldown"):Wait()
		employeeCooldown = employeeModel:GetAttribute("Cooldown")
	end
	employeeCooldown = tonumber(employeeCooldown) or 1

	local employeeHead = employeeModel:WaitForChild("Head", 5)
	if not employeeHead then
		return
	end

	local slotNum = employeeModel:GetAttribute("Slot") or "0"
	local guiName = "MoneyBar_" .. employeeModel.Name .. "_" .. tostring(slotNum)
	if PlayerGui:FindFirstChild(guiName) then
		return
	end

	local employeeMoneyBar = employeeMoneyBarTemplate:Clone()
	employeeMoneyBar.Name = guiName
	employeeMoneyBar.Adornee = employeeHead
	employeeMoneyBar.Parent = PlayerGui

	--Visual moneybar progress
	StartMoneyBarProgress(employeeMoneyBar, employeeCooldown)

	--Clean up when employeeModel got removed from workspace
	employeeModel.AncestryChanged:Connect(function(_, parent)
		if not parent then
			StopMoneyBarProgress(employeeMoneyBar)
		end
	end)
end

-- 1. Xử lý cho tất cả NPC đã có sẵn trong game khi vừa load Client
for _, employee in ipairs(CollectionService:GetTagged("ActiveEmployee")) do
	task.spawn(SetupEmployeeMoneyBar, employee)
end

-- 2. Lắng nghe NPC mới được trang bị vào bàn sau này
CollectionService:GetInstanceAddedSignal("ActiveEmployee"):Connect(SetupEmployeeMoneyBar)

return EmployeeVisualController
