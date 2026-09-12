--!strict
local Debris = game:GetService("Debris")
local ServerScriptService = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local DataManager = require(ServerScriptService.Services.DataService.DataManager)

--Utils
local SetupData = require(RS.Shared.Data.SetupData)

local TICK_RATE_LOOP = 0.5 --Time for looping through each player to calculate their money
local OFFLINE_CAP = 28800 --offline max seconds

local IncomeService = {}

local activeTimers = {}

function IncomeService.ProcessOfflineIncome(player: Player)
	local playerData = DataManager.GetData(player)
	if not playerData then
		return
	end
	local lastPlayedTime = playerData.LastPlayed
	if lastPlayedTime == 0 then
		return
	end

	local offlineTime = os.time() - lastPlayedTime
	if offlineTime >= OFFLINE_CAP then
		offlineTime = OFFLINE_CAP
	end

	print("Playe has been offline for " .. offlineTime)
	local totalOfflineMoney = 0

	--Loop through all employees in player slot
	local slotsData = playerData.Slots
	for key, value in pairs(slotsData) do
		local setupIndex = value.Setup
		local employeeUUID = value.Employee

		--Only calculate slot has employee
		if setupIndex and employeeUUID then
			local setupData = SetupData[setupIndex]
			if not setupData then
				continue
			end
			local setupCashMulti = setupData.MoneyMultiply

			local employeeRecord = DataManager.GetNPCRecord(player, employeeUUID)
			if not employeeRecord then
				continue
			end
			local employeePower = employeeRecord.Power
			local cooldownReduction = setupData.CooldownReduction or 0
			local actualCooldown = employeeRecord.Cooldown * (1 - (cooldownReduction / 100))
			actualCooldown = math.max(actualCooldown, 0.1) --Không để chia cho 0 nếu chia cho không thì nó thành inf

			local moneyGenerated = (offlineTime / actualCooldown) * employeePower * setupCashMulti

			totalOfflineMoney += moneyGenerated
		end
	end

	--Save this money amount to uncollected money
	DataManager.AddUncollectedCash(player, math.floor(totalOfflineMoney))
	print("Total offline money generated " .. totalOfflineMoney)
end

function IncomeService.ProcessOnlineIncome()
	task.spawn(function()
		while task.wait(TICK_RATE_LOOP) do
			for _, player in Players:GetPlayers() do
				local playerData = DataManager.GetData(player)
				if not playerData then
					continue
				end

				local playerSlotsData = playerData.Slots
				--Danh sach employee visual billboard ui trong tick nay
				local incomeVisualThisTick = {}

				local userId = player.UserId
				if not activeTimers[userId] then
					activeTimers[userId] = {}
				end
				local playerTimers = activeTimers[userId]

				-- Bảng lưu tạm UUID đang trang bị để dọn dẹp UUID đã gỡ
				local currentActiveUUIDs = {}

				for slotNum, slotData in pairs(playerSlotsData) do
					local setupIndex = slotData.Setup
					local employeeUUID = slotData.Employee

					if employeeUUID and employeeUUID ~= "" and setupIndex and setupIndex ~= "" then
						currentActiveUUIDs[employeeUUID] = true

						local employeeRecord = DataManager.GetNPCRecord(player, employeeUUID)
						local setupInfo = SetupData[setupIndex]

						if employeeRecord and setupInfo then
							local cooldownReduction = setupInfo.CooldownReduction or 0
							local actualCooldown = employeeRecord.Cooldown * (1 - (cooldownReduction / 100))

							--Check if empoyee existed inside the activeTimers array yet
							if not playerTimers[employeeUUID] then
								playerTimers[employeeUUID] = actualCooldown
							end

							--Tru di thoi gian tick rate
							playerTimers[employeeUUID] -= TICK_RATE_LOOP

							if playerTimers[employeeUUID] <= 0 then
								local timePassed = actualCooldown + math.abs(playerTimers[employeeUUID])
								local cyclesCompleted = math.floor(timePassed / actualCooldown)

								--Tru phan con lai trong time da troi qua vao lan tiep theo
								local leftoverTime = timePassed % actualCooldown
								playerTimers[employeeUUID] = actualCooldown - leftoverTime

								--Calculate money player get
								local setupMultiply = setupInfo.MoneyMultiply
								local totalMoneyEarned = math.floor(employeeRecord.Power * setupMultiply)
									* cyclesCompleted

								DataManager.AddUncollectedCash(player, totalMoneyEarned)

								--Luu vao trong visual array de visual billboard va popup money
								--Luu y la billboard ui loop lien tuc nen khong can quan tam
								table.insert(incomeVisualThisTick, {
									SlotNum = tonumber(slotNum), --để slot nào vừa cộng tiền
									Amount = totalMoneyEarned,
								})
							end
						end
					end
				end

				if #incomeVisualThisTick > 0 then
					--TODO: Fire event toi client de pop up cash
					RS.Remotes.BaseEvents.EmployeeMoneyBar:FireClient(player, incomeVisualThisTick)
				end

				-- Dọn dẹp rác: Nếu có timer nào trong playerTimers mà không nằm trong currentActiveUUIDs thì xóa luôn
				for uuid, _ in pairs(playerTimers) do
					if not currentActiveUUIDs[uuid] then
						playerTimers[uuid] = nil
					end
				end

				-- (ĐÃ XÓA): DataManager.SaveLastPlayedTime(player) ở đây vì gọi mỗi 0.5s là quá tải DataStore!
			end
		end
	end)
end

-- Dọn dẹp toàn bộ Timer khi người chơi thoát
Players.PlayerRemoving:Connect(function(player)
	if activeTimers[player.UserId] then
		activeTimers[player.UserId] = nil
	end
end)

return IncomeService
