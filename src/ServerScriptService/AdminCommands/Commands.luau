--Services
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

--Data
local DataManager = require(ServerScriptService.Data.DataManager)

local Commands = {}

function Commands.Givespeed(player: Player, amount: number)
	if tonumber(amount[1]) then
		player.Character.Humanoid.WalkSpeed = tonumber(amount[1])
		print("speed gived")
	end
end

function Commands.Resetdata(playerUsedCommand: Player, playerNamePrefix) --playerNamePrefix is an array of string
	local lowerPrefix = string.lower(playerNamePrefix[1])

	--Get player id by player's prefix name
	for _, player in Players:GetPlayers() do
		local lowerName = string.lower(player.Name)

		if string.sub(lowerName, 1, #lowerPrefix) == lowerPrefix then
			DataManager.ResetData(player)
			break
		end
	end
end

function Commands.Money(playerUsedCommand: Player, amount: number)
	if tonumber(amount[1]) then
		DataManager.AddCash(playerUsedCommand, amount[1])
	end
end

return Commands
