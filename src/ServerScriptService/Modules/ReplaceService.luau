--SERVICES
local RS = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--Modules
local InventoryService = require(ServerScriptService.Modules.InventoryService)
local DataManager = require(ServerScriptService.Data.DataManager)
local Base = require(ServerScriptService.Modules.Base)

--ObjectsData
local SetupData = require(RS.Shared.Data.SetupData)

local ReplaceService = {}

function ReplaceService.HanldeReplace()
	RS.Remotes.Inventory.ReplaceSetup.OnServerEvent:Connect(
		function(player: Player, slotNum: number, oldSetupIndex: string, newSetupIndex: string)
			local isPlayerHasSetUp = InventoryService.HasSetup(player, newSetupIndex)

			--verify
			local playerData = DataManager.GetData(player)
            
			-- Khi lưu vào DataStore, key là số nguyên sẽ bị biến thành chuỗi (String)
			-- Nên ta phải gọi tostring(slotNum) để chắc chắn lấy được data
			local whichSetUpAtSlot = playerData.Slots[tostring(slotNum)] or playerData.Slots[slotNum]

			if isPlayerHasSetUp and whichSetUpAtSlot then
                -- Sanity Check (Đối chiếu chéo): Xem đồ ở Slot hiện tại có đúng là cái đồ cũ Client báo lên không?
                if whichSetUpAtSlot.Setup == oldSetupIndex then
				    InventoryService.SwapSetup(player, oldSetupIndex, newSetupIndex) --Cong tru so luong trong inv
				    DataManager.UpdateSlot(player, slotNum, newSetupIndex)

				    local newSetupName = SetupData[newSetupIndex].Name
				    print(newSetupName)
				    Base.ReplaceSetupAtSlot(player, slotNum, newSetupName)
                else
                    warn("Lỗi đồng bộ: Client báo bàn cũ là", oldSetupIndex, "nhưng Server lại thấy là", whichSetUpAtSlot.Setup)
                end
			end
		end
	)
end

task.spawn(ReplaceService.HanldeReplace)

return ReplaceService
