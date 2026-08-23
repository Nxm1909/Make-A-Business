--!strict
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Remotes = RS.Remotes
local BaseGui = RS.Components.Gui.Base

local BaseUI = {}

function BaseUI.AddPlayerThumbnail(player: Player, base: Model)
	local playerThumbnail = BaseGui:WaitForChild("PlayerThumbnail"):Clone()
	
	playerThumbnail.TextLabel.Text = "Your base"

	local image = Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size352x352)
	playerThumbnail.ImageLabel.Image = image
	playerThumbnail.Parent = base
end

return BaseUI

