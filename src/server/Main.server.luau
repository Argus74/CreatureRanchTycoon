--!strict
-- Server entry point. Synced to ServerScriptService.Server.Main by Rojo.

local PlayerDataService = require(script.Parent.PlayerData.PlayerDataService)
local ValidatedRemote = require(script.Parent.Net.ValidatedRemote)
local TickService = require(script.Parent.Production.TickService)
local ProductionService = require(script.Parent.Production.ProductionService)
local DebugCurrencyLogger = require(script.Parent.Production.DebugCurrencyLogger)
local AssignmentService = require(script.Parent.Creatures.AssignmentService)
local HatcheryService = require(script.Parent.Creatures.HatcheryService)
local StationUpgradeService = require(script.Parent.Stations.StationUpgradeService)
local PlayerStateService = require(script.Parent.PlayerData.PlayerStateService)
local PlotService = require(script.Parent.Plots.PlotService)

PlayerDataService.Init()
ValidatedRemote.Init()
TickService.Init()
ProductionService.Init()
DebugCurrencyLogger.Init()
AssignmentService.Init()
HatcheryService.Init()
StationUpgradeService.Init()
PlayerStateService.Init()
PlotService.Init()
