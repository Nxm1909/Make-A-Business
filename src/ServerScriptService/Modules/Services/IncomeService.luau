--!strict
local Debris = game:GetService("Debris")
local ServerScriptService = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local DataManager = require(ServerScriptService.Data.DataManager)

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

	print("heloo")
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
				return
			end
			local setupCashMulti = setupData.MoneyMultiply

			local employeeRecord = DataManager.GetNPCRecord(player, employeeUUID)
			if not employeeRecord then
				return
			end
			local employeePower = employeeRecord.Power
			local cooldownReduction = setupData.CooldownReduction or 0
			local actualCooldown = employeeRecord.Cooldown * (1 - (cooldownReduction / 100))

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
					return
				end

				local playerSlotsData = playerData.Slots
				--Danh sach employee visual billboard ui trong tick nay
				local incomeVisualThisTick = {}

				for slotNum, slotData in pairs(playerSlotsData) do
					local setupIndex = slotData.Setup
					local employeeUUID = slotData.Employee

					if employeeUUID and employeeUUID ~= "" and setupIndex and setupIndex ~= "" then
						local employeeRecord = DataManager.GetNPCRecord(player, employeeUUID)
						local setupInfo = SetupData[setupIndex]

						if employeeRecord and setupInfo then
							local cooldownReduction = setupInfo.CooldownReduction or 0
							local actualCooldown = employeeRecord.Cooldown * (1 - (cooldownReduction / 100))

							--Check if empoyee existed inside the activeTimers array yet
							if not activeTimers[employeeUUID] then
								activeTimers[employeeUUID] = actualCooldown
							end

							--Tru di thoi gian tick rate
							activeTimers[employeeUUID] -= TICK_RATE_LOOP

							if activeTimers[employeeUUID] <= 0 then
								local timePassed = actualCooldown + math.abs(activeTimers[employeeUUID])
								local cyclesCompleted = math.floor(timePassed / actualCooldown)

								--Tru phan con lai trong time da troi qua vao lan tiep theo
								local leftoverTime = timePassed % actualCooldown
								activeTimers[employeeUUID] = actualCooldown - leftoverTime

								--Calculate money player get
								local setupMultiply = setupInfo.MoneyMultiply
								local totalMoneyEarned = math.floor(employeeRecord.Power * setupMultiply)
									* cyclesCompleted

								DataManager.AddUncollectedCash(player, totalMoneyEarned)

								--Luu vao trong visual array de visual billboard va popup money
								--Luu y la billboard ui loop lien tuc nen khong can quan tam
								table.insert(incomeVisualThisTick, {
									UUDI = employeeUUID,
									Amount = totalMoneyEarned,
								})
							end
						end
					end
				end

				if #incomeVisualThisTick > 0 then
					--TODO: Fire event toi client de pop up cash
				end

				--Save last played for player per tick
				DataManager.SaveLastPlayedTime(player)
			end
		end
	end)
end
return IncomeService
