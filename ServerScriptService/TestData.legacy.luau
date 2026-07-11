local DataManager = require(script.Parent.Data.DataManager)

while true do
	for _, player in game:GetService("Players"):GetPlayers() do
		DataManager.AddCash(player, 100)
	end
	task.wait(2)
end