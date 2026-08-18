--!strict
-- The headless economy core: foragers -> Berries, Refinery converts Berries -> Essence,
-- Market -> Coins. Computed once per live tick via TickService, and once per join as a
-- bulk offline-earnings catch-up -- both call the same computeProduction so the two paths
-- can never diverge.
--
-- Power is aggregated from each station's real AssignedCreatures (Phase 2) -- no more
-- hardcoded per-job constants. The Silo-cap clamp below is also the overflow/waste
-- mechanic: once real creature counts create a forage/refine imbalance, excess Berries
-- pile toward the cap and are discarded there.

local Players = game:GetService("Players")

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local TuningConfig = require(Config:WaitForChild("TuningConfig"))
local StationConfig = require(Config:WaitForChild("StationConfig"))
local CreatureConfig = require(Config:WaitForChild("CreatureConfig"))
type StationName = StationConfig.StationName
type CreatureEntry = CreatureConfig.CreatureEntry

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ProfileTemplate = require(script.Parent.Parent.PlayerData.ProfileTemplate)
local TickService = require(script.Parent.TickService)

type Profile = ProfileTemplate.Profile

local function findCreatureConfig(speciesId: number): CreatureEntry?
	for _, entry in CreatureConfig do
		if entry.Id == speciesId then
			return entry
		end
	end
	return nil
end

local function stationPower(stationName: StationName, profile: Profile): number
	local total = 0
	for _, uid in profile.Stations[stationName].AssignedCreatures do
		local record = profile.Creatures[uid]
		if record then
			local creatureConfig = findCreatureConfig(record.SpeciesId)
			if creatureConfig then
				total += creatureConfig.Power
			end
		end
	end
	return total
end

local ProductionService = {}

-- Exported (not local) because expedition Berry rewards clamp against the same cap --
-- the Silo must stay the single overflow dial for every Berries source.
function ProductionService.SiloCapacity(profile: Profile): number
	local tier = profile.Stations.Silo.Tier
	return TuningConfig.BaseSiloCapacity * StationConfig.Silo.Tiers[tier].OutputMult
end

local function stationOutputMult(stationName: StationName, profile: Profile): number
	local tier = profile.Stations[stationName].Tier
	return StationConfig[stationName].Tiers[tier].OutputMult
end

local function computeProduction(profile: Profile, dt: number)
	-- 1. Forage: Pasture -> Berries, clamped to the Silo cap.
	local forageAmount = stationPower("Pasture", profile) * TuningConfig.BaseForageRate * stationOutputMult("Pasture", profile) * dt
	profile.Currencies.Berries = math.min(profile.Currencies.Berries + forageAmount, ProductionService.SiloCapacity(profile))

	-- 2. Refine: Refinery consumes available (post-clamp) Berries, produces Essence.
	local refineCapacity = stationPower("Refinery", profile) * TuningConfig.BaseRefineThroughput * stationOutputMult("Refinery", profile) * dt
	local berriesRefined = math.min(refineCapacity, profile.Currencies.Berries)
	profile.Currencies.Berries -= berriesRefined
	profile.Currencies.Essence += berriesRefined / TuningConfig.ConversionRatio

	-- 3. Market: Coins, independent of Berries/Essence.
	profile.Currencies.Coins += stationPower("Market", profile) * TuningConfig.BaseCoinRate * stationOutputMult("Market", profile) * dt
end

local function handleJoin(player: Player)
	local profile = PlayerDataService.WaitForProfile(player)

	if profile.LastOffline == 0 then
		return -- sentinel: brand-new profile, never had a prior session, nothing to catch up
	end

	local elapsed = math.min(os.time() - profile.LastOffline, TuningConfig.OfflineEarningsCapSeconds)
	if elapsed <= 0 then
		return
	end

	computeProduction(profile, elapsed)
end

function ProductionService.Init()
	TickService.RegisterHandler(function(_player: Player, profile: Profile, dt: number)
		computeProduction(profile, dt)
	end)

	for _, player in Players:GetPlayers() do
		task.spawn(handleJoin, player)
	end
	Players.PlayerAdded:Connect(handleJoin)
end

return ProductionService
