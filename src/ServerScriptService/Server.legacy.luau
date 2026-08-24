--SERVICES
local ServerScriptService = game:GetService("ServerScriptService")

local Services = ServerScriptService:WaitForChild("Services")
local Base = require(Services.Core.Base)
local UpgradeBoard = require(Services.Core.UpgradeBoardServer)
local SetupShop = require(Services.ShopService.SetupShop)
local ReplaceService = require(Services.Core.ReplaceService)
local HireNPC = require(Services.NPCService.HireNPC)
local NPCSpawner = require(Services.NPCService.NPCSpawner)
local NPCManager = require(Services.NPCService.NPCManager)
local MoneyPadManager = require(Services.EconomyService.MoneyPadManager)
local EmployeeUpgradeService = require(Services.PlayerService.EmployeeUpgradeService)
