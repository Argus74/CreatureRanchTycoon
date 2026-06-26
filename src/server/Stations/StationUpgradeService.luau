--!strict
-- Spend Essence to raise a station's Tier (Phase 3). OutputMult/Slots effects are already
-- automatic -- ProductionService and AssignmentService both read profile.Stations[name].Tier
-- live and index StationConfig[name].Tiers[tier] dynamically, so mutating Tier here is the
-- only code this needs; no other module changes.

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local StationConfig = require(Config:WaitForChild("StationConfig"))
type StationName = StationConfig.StationName

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ValidatedRemote = require(script.Parent.Parent.Net.ValidatedRemote)
local PlotService = require(script.Parent.Parent.Plots.PlotService)
local StationVisualsService = require(script.Parent.Parent.Plots.StationVisualsService)

type UpgradeArgs = { StationName: StationName }

local function validateUpgrade(player: Player, stationName: any): (boolean, UpgradeArgs?)
	if typeof(stationName) ~= "string" or StationConfig[stationName :: StationName] == nil then
		return false
	end

	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end

	local station = profile.Stations[stationName :: StationName]
	local nextTier = station.Tier + 1
	if nextTier > #StationConfig[stationName :: StationName].Tiers then
		return false -- already at max tier
	end

	local cost = StationConfig[stationName :: StationName].Tiers[nextTier].UpgradeCost
	if profile.Currencies.Essence < cost then
		return false
	end

	return true, { StationName = stationName :: StationName }
end

local StationUpgradeService = {}

function StationUpgradeService.Init()
	ValidatedRemote.BindFunction(
		"UpgradeStation",
		validateUpgrade,
		{ MaxCalls = 10, WindowSeconds = 1 },
		function(player: Player, sanitized: UpgradeArgs)
			local profile = PlayerDataService.GetProfile(player)
			if profile == nil then
				return false
			end

			local station = profile.Stations[sanitized.StationName]
			local cost = StationConfig[sanitized.StationName].Tiers[station.Tier + 1].UpgradeCost
			profile.Currencies.Essence -= cost
			station.Tier += 1

			-- Phase 4 "ranch visibly grows": reveal this tier's parts on the player's plot.
			local plot = PlotService.GetPlot(player)
			if plot then
				StationVisualsService.ApplyStation(plot, sanitized.StationName, station.Tier)
			end

			return true
		end
	)
end

return StationUpgradeService
