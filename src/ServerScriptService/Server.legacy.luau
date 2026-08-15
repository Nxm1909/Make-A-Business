--SERVICES
local ServerScriptService = game:GetService("ServerScriptService")

local modulesFolder = game:GetService("ServerScriptService").Modules
local Base = require(modulesFolder.Base)
local UpgradeBoard = require(modulesFolder.UpgradeBoardServer)
local SetupShop = require(modulesFolder.ShopService.SetupShop)
local ReplaceService = require(modulesFolder.ReplaceService)
local HireNPC = require(ServerScriptService.Modules.NPC.HireNPC)
local NPCSpawner = require(ServerScriptService.Modules.NPC.NPCSpawner)
local NPCManager = require(ServerScriptService.Modules.NPC.NPCManager)
local MoneyPadManager = require(ServerScriptService.Modules.Manager.MoneyPadManager)
local EmployeeUpgradeService = require(ServerScriptService.Modules.Services.EmployeeUpgradeService)
