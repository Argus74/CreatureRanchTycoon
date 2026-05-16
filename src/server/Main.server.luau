--!strict
-- Server entry point. Synced to ServerScriptService.Server.Main by Rojo.

local PlayerDataService = require(script.Parent.PlayerData.PlayerDataService)
local ValidatedRemote = require(script.Parent.Net.ValidatedRemote)
local TickService = require(script.Parent.Production.TickService)
local ProductionService = require(script.Parent.Production.ProductionService)
local DebugCurrencyLogger = require(script.Parent.Production.DebugCurrencyLogger)
local AssignmentService = require(script.Parent.Creatures.AssignmentService)

PlayerDataService.Init()
ValidatedRemote.Init()
TickService.Init()
ProductionService.Init()
DebugCurrencyLogger.Init()
AssignmentService.Init()
