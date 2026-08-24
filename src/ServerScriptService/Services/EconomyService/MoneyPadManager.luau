--!strict
--SERVICES--
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

--MODULES--
local DataManager = require(ServerScriptService.Services.DataService.DataManager)

local MoneyPadManager = {}
local touchingDebounce = {}

local function OnMoneyPadTouched(partTouched: BasePart, baseOwner: Player)
	local character = partTouched.Parent
	local humanoid = character:FindFirstChild("Humanoid")
	if not humanoid then
		return
	end

	local player = Players:GetPlayerFromCharacter(character)
	if player.UserId ~= baseOwner.UserId then
		return
	end
	--Set debounces for player
	if touchingDebounce[baseOwner.UserId] == true then
		return
	end
	touchingDebounce[baseOwner.UserId] = true

	DataManager.CollectUncollectedCash(baseOwner)

	task.wait(0.5)
	touchingDebounce[baseOwner.UserId] = false
end

function MoneyPadManager.DetectMoneyPadTouched(player: Player, playerBase: Model)
	if not playerBase then
		warn("Player base is not exist")
		return
	end
	local collectButton = playerBase.MoneyPad:FindFirstChild("Button")
	local viewPart = playerBase.MoneyPad:FindFirstChild("ShowPad")

	--money button touches fire event
	collectButton.Touched:Connect(function(hit)
		OnMoneyPadTouched(hit, player)
	end)
end

return MoneyPadManager
