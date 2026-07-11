--SERVICES
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local AdminDataStore = DataStoreService:GetDataStore("AdminDataStore")

local CommandsModule = require(script.Parent.Commands)
local Config = script.Parent.Config
local Prefix = "/"

Players.PlayerAdded:Connect(function(player)
	player.Chatted:Connect(function(Message)
		
		local msgStartWithPrefix = string.match(Message, "^"..Prefix)
		
		--Check if player is admin
		local PlayerIsAdmin, ErrorMsg = pcall(function()
			AdminDataStore:GetAsync(player.UserId)
		end)
		
		if msgStartWithPrefix and PlayerIsAdmin then
			local Message = string.split(Message, Prefix)
			
			local splitString = string.split(Message[2], " ")
			
			local command = splitString[1]
			command = string.upper(string.sub(command, 1, 1))..string.lower(string.sub(command, 2, -1))
			
			--if command exist
			if CommandsModule[command] then
				local commandArgs = splitString
				table.remove(commandArgs, 1)
				CommandsModule[command](player, commandArgs)
			end
		end
	end)
end)

game.DataStoreService:GetDataStore("AdminDataStore"):SetAsync(10827419399, true)