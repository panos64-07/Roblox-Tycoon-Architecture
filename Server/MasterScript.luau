local ServerScriptService = game:GetService("ServerScriptService")

local DataService = require(ServerScriptService.Modules.DataService)
local MonetizationService = require(ServerScriptService.Modules.MonetizationService)
local TycoonService = require(ServerScriptService.Modules.TycoonService)
local RebirthService = require(ServerScriptService.Modules.RebirthService)

local TycoonsFolder = workspace:WaitForChild("Tycoons")

DataService.Start()
MonetizationService.Start()
RebirthService.Start()
TycoonService.InitializeDoors(TycoonsFolder)

print("Game Started: All services running smoothly.")
