local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Remotes = RS.Remotes
local player = Players.LocalPlayer
local upgradeBoardSUI = player.PlayerGui:WaitForChild("SurfaceGuis"):WaitForChild("UpgradeBoard")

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
	if not playerLeaderstats then return end
	
	local currentOwnedTable = playerLeaderstats:FindFirstChild("SlotsOwned").Value
	upgradeDetail.Text = currentOwnedTable .. "  >>  " .. currentOwnedTable	+ 1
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

task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats")
	local slotsValue = leaderstats:WaitForChild("SlotsOwned")

	-- Mỗi khi Server xử lý mua bàn xong và tự cộng số, hàm này sẽ chạy để cập nhật UI
	slotsValue.Changed:Connect(function()
		UpgradeBoardClient.UpdateTableUIDetail(player)
		purchaseUpgradeSound:Play() -- Play the purchase sound
	end)
end)

--Max upgrade alert
Remotes.MaxUpgradeAlert.OnClientEvent:Connect(function(msg)
	local copyAlertText = alertText:Clone()
	copyAlertText.Parent = alertFrame
	copyAlertText.Text = msg
	copyAlertText.TextColor3 = Color3.fromRGB(194, 0, 0)
	copyAlertText.Visible = true
	
	purchaseFailed:Play()
	game:GetService("Debris"):AddItem(copyAlertText, 1)
end)

return UpgradeBoardClient
