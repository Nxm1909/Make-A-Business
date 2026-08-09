local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Remotes = RS.Remotes
local player = Players.LocalPlayer
local upgradeBoardSUI = player.PlayerGui:WaitForChild("SurfaceGuis"):WaitForChild("UpgradeBoard")
--UTILS--
local FormatText = require(RS.Shared.Utils.FormatText)

--SOUNDS
local purchaseUpgradeSound = RS.Components.Sounds.UpgradeBoard:WaitForChild("Purchase Button Selected")
local purchaseFailed = RS.Components.Sounds.UpgradeBoard:WaitForChild("Purchase Upgrade Failed")

--ALERTS
local alertFrame = player.PlayerGui:FindFirstChild("AlertGui").AlertFrame
local alertText = alertFrame.TextLabel

local debounce = false
local coolDownTime = 0.5

local UpgradeBoardClient = {}
local currentBase = nil

function UpgradeBoardClient.AddSurfaceGui(player: Player, baseModel: Model)
	upgradeBoardSUI = player.PlayerGui:WaitForChild("SurfaceGuis").UpgradeBoard
	upgradeBoardSUI.Adornee = baseModel.UpgradeBoard:WaitForChild("Main")
	currentBase = baseModel
end

function UpgradeBoardClient.UpdateTableUIDetail(player: Player)
	upgradeBoardSUI = player.PlayerGui:WaitForChild("SurfaceGuis").UpgradeBoard

	local upgradeDetail = upgradeBoardSUI.TableUpgrade:FindFirstChild("Detail")
	local playerLeaderstats = player:WaitForChild("leaderstats")
	if not playerLeaderstats then
		return
	end

	local currentOwnedTable = playerLeaderstats:FindFirstChild("SlotsOwned").Value
	upgradeDetail.Text = currentOwnedTable .. "  >>  " .. currentOwnedTable + 1
end

--HANDLE LOGICS
--Buy new table
upgradeBoardSUI.TableUpgrade.BuyButton.MouseButton1Click:Connect(function()
	if not debounce then
		debounce = true
		if not purchaseUpgradeSound.IsLoaded then
			purchaseUpgradeSound.Loaded:Wait()
		end
		Remotes.UpgradeBoard:FireServer("Table upgrade", currentBase)

		task.wait(coolDownTime)
		debounce = false
	end
end)

--Buy new floor
upgradeBoardSUI.FloorUpgrade.BuyButton.MouseButton1Click:Connect(function()
	if not debounce then
		debounce = true
		if not purchaseUpgradeSound.IsLoaded then
			purchaseUpgradeSound.Loaded:Wait()
		end
		Remotes.UpgradeBoard:FireServer("Floor upgrade", currentBase)

		task.wait(coolDownTime)
		debounce = false
	end
end)

task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats")
	local slotsValue = leaderstats:WaitForChild("SlotsOwned")

	-- Mỗi khi Server xử lý mua bàn xong và tự cộng số, hàm này sẽ chạy để cập nhật UI
	-- slotsValue.Changed:Connect(function()
	-- 	UpgradeBoardClient.UpdateTableUIDetail(player)
	-- 	purchaseUpgradeSound:Play() -- Play the purchase sound
	-- end)
end)

Remotes.UpgradeBoardAlert.OnClientEvent:Connect(function(messageType, msg)
	if messageType == "Warning" then
		local copyAlertText = alertText:Clone()
		copyAlertText.Parent = alertFrame
		copyAlertText.Text = msg
		copyAlertText.TextColor3 = Color3.fromRGB(194, 0, 0)
		copyAlertText.Visible = true

		purchaseFailed:Play()
		game:GetService("Debris"):AddItem(copyAlertText, 1)
	end
end)

Remotes.UpgradeBoard.OnClientEvent:Connect(function(upgradeType: string, nextPriceOrStatus: any, nextLevel: number)
	if upgradeType == "Table upgrade" then
		local setupDetail = upgradeBoardSUI.TableUpgrade:FindFirstChild("Detail")
		if nextPriceOrStatus == "Max" then
			upgradeBoardSUI.TableUpgrade.BuyButton.Text = "MAX TABLES"
			upgradeBoardSUI.TableUpgrade.Detail.Text = tostring(nextLevel) .. " (MAX)"
		else
			upgradeBoardSUI.TableUpgrade.BuyButton.Text = "$" .. FormatText.FormatNumber(nextPriceOrStatus)
			if setupDetail then
				setupDetail.Text = tostring(nextLevel - 1) .. "  >>  " .. tostring(nextLevel)
			end
		end
	elseif upgradeType == "Floor upgrade" then
		local floorDetail = upgradeBoardSUI.FloorUpgrade:FindFirstChild("Detail")
		if nextPriceOrStatus == "Max" then
			upgradeBoardSUI.FloorUpgrade.BuyButton.Text = "MAX FLOORS"
			if floorDetail then
				floorDetail.Text = tostring(nextLevel) .. " (MAX)"
			end
		else
			upgradeBoardSUI.FloorUpgrade.BuyButton.Text = "$" .. FormatText.FormatNumber(nextPriceOrStatus)
			if floorDetail then
				floorDetail.Text = tostring(nextLevel - 1) .. "  >>  " .. tostring(nextLevel)
			end
		end
	end
end)

return UpgradeBoardClient
