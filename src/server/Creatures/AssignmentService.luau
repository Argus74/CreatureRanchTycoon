--!strict
-- Assign/unassign creature <-> station (Phase 2). The only station targets are the three
-- production jobs (Pasture/Refinery/Market) -- Hatchery and Silo aren't "jobs" a creature
-- works, so they're simply absent from STATION_AFFINITY and any attempt to target them
-- is rejected by the same lookup that rejects an invalid station name.

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local CreatureConfig = require(Config:WaitForChild("CreatureConfig"))
local StationConfig = require(Config:WaitForChild("StationConfig"))
type StationName = StationConfig.StationName
type CreatureEntry = CreatureConfig.CreatureEntry

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ProfileTemplate = require(script.Parent.Parent.PlayerData.ProfileTemplate)
local ValidatedRemote = require(script.Parent.Parent.Net.ValidatedRemote)
local PlotService = require(script.Parent.Parent.Plots.PlotService)
local CreatureDisplayService = require(script.Parent.Parent.Plots.CreatureDisplayService)

type Profile = ProfileTemplate.Profile

local STATION_AFFINITY: { [StationName]: CreatureConfig.Affinity } = {
	Pasture = "Forager",
	Refinery = "Refiner",
	Market = "Merchant",
}

local function findCreatureConfig(speciesId: number): CreatureEntry?
	for _, entry in CreatureConfig do
		if entry.Id == speciesId then
			return entry
		end
	end
	return nil
end

local function removeFromAllStations(profile: Profile, uid: string)
	for _, station in profile.Stations do
		local index = table.find(station.AssignedCreatures, uid)
		if index then
			table.remove(station.AssignedCreatures, index)
			return
		end
	end
end

type AssignArgs = { uid: string, stationName: StationName }

local function validateAssign(player: Player, uid: any, stationName: any): (boolean, AssignArgs?)
	if typeof(uid) ~= "string" or typeof(stationName) ~= "string" then
		return false
	end

	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end

	local creatureRecord = profile.Creatures[uid]
	if creatureRecord == nil then
		return false -- ownership check: player doesn't have this creature
	end

	local requiredAffinity = STATION_AFFINITY[stationName :: StationName]
	if requiredAffinity == nil then
		return false -- not a production station (Hatchery/Silo) or an invalid name
	end

	local creatureConfig = findCreatureConfig(creatureRecord.SpeciesId)
	if creatureConfig == nil then
		return false
	end

	if creatureConfig.Affinity ~= requiredAffinity and creatureConfig.Affinity ~= "Hybrid" then
		return false -- affinity mismatch; only Hybrid creatures can enter any production station
	end

	local station = profile.Stations[stationName :: StationName]
	local alreadyThere = table.find(station.AssignedCreatures, uid) ~= nil
	if not alreadyThere then
		local slots = StationConfig[stationName :: StationName].Tiers[station.Tier].Slots
		if #station.AssignedCreatures >= slots then
			return false -- slot limit
		end
	end

	return true, { uid = uid, stationName = stationName :: StationName }
end

type UnassignArgs = { uid: string }

local function validateUnassign(player: Player, uid: any): (boolean, UnassignArgs?)
	if typeof(uid) ~= "string" then
		return false
	end

	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end

	if profile.Creatures[uid] == nil then
		return false -- ownership check
	end

	return true, { uid = uid }
end

local AssignmentService = {}

function AssignmentService.Init()
	ValidatedRemote.BindFunction(
		"AssignCreature",
		validateAssign,
		{ MaxCalls = 10, WindowSeconds = 1 },
		function(player: Player, sanitized: AssignArgs)
			local profile = PlayerDataService.GetProfile(player)
			if profile == nil then
				return false
			end
			removeFromAllStations(profile, sanitized.uid)
			table.insert(profile.Stations[sanitized.stationName].AssignedCreatures, sanitized.uid)

			-- An assign can also be a move (removeFromAllStations above), so refresh every
			-- assignable station's display rather than tracking which one it left.
			local plot = PlotService.GetPlot(player)
			if plot then
				CreatureDisplayService.RefreshAssignable(plot, profile)
			end

			return true
		end
	)

	ValidatedRemote.BindFunction(
		"UnassignCreature",
		validateUnassign,
		{ MaxCalls = 10, WindowSeconds = 1 },
		function(player: Player, sanitized: UnassignArgs)
			local profile = PlayerDataService.GetProfile(player)
			if profile == nil then
				return false
			end
			removeFromAllStations(profile, sanitized.uid)

			local plot = PlotService.GetPlot(player)
			if plot then
				CreatureDisplayService.RefreshAssignable(plot, profile)
			end

			return true
		end
	)
end

return AssignmentService
