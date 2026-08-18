--!strict
-- The player profile schema (GDD §13) and the default table ProfileService grants to
-- brand-new profiles. `Default` is also what `Profile:Reconcile()` fills missing fields
-- from when the schema grows, so every field here must have a safe zero-value.

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local StationConfig = require(Config:WaitForChild("StationConfig"))
local RarityConfig = require(Config:WaitForChild("RarityConfig"))
type StationName = StationConfig.StationName
type RarityName = RarityConfig.RarityName

export type CreatureRecord = {
	SpeciesId: number, -- CreatureConfig entry Id
	Rarity: RarityName,
	TraitState: { [string]: any }, -- trait effects are stubbed until Phase 2
}

export type StationRecord = {
	Tier: number,
	AssignedCreatures: { string }, -- creature uids
}

export type DailyStreak = {
	LastClaim: number,
	Day: number,
}

export type ActiveExpedition = {
	ExpeditionId: string, -- ExpeditionConfig key; doubles as the Active table key (one run per type)
	CreatureUids: { string },
	StartTime: number, -- os.time()
	-- StartTime + Duration / (1 + Σ Power(Explorer|Hybrid sent) × TuningConfig.BaseExploreSpeedBonus),
	-- baked at start so offline completion is a pure wall-clock check, immune to config retunes.
	EndTime: number,
}

export type ExpeditionState = {
	Active: { [string]: ActiveExpedition }, -- keyed by ExpeditionId
}

export type Profile = {
	SchemaVersion: number,
	Currencies: {
		Berries: number,
		Essence: number,
		Coins: number,
	},
	Creatures: { [string]: CreatureRecord }, -- keyed by creature uid
	Stations: { [StationName]: StationRecord },
	Rebirths: number,
	PrestigeMult: number,
	DailyStreak: DailyStreak,
	Expeditions: ExpeditionState,
	UnlockedZones: { string },
	LastOffline: number,
	HasHatchedBefore: boolean, -- gates the guaranteed-Refiner first hatch (see HatcheryService)
}

local function buildDefaultStations(): { [StationName]: StationRecord }
	local stations = {} :: { [StationName]: StationRecord }
	for stationName in pairs(StationConfig) do
		stations[stationName] = {
			Tier = 1,
			AssignedCreatures = {},
		}
	end
	return stations
end

local Default: Profile = {
	SchemaVersion = 1,
	Currencies = {
		Berries = 0,
		Essence = 0,
		Coins = 0,
	},
	Creatures = {},
	Stations = buildDefaultStations(),
	Rebirths = 0,
	PrestigeMult = 1,
	DailyStreak = {
		LastClaim = 0,
		Day = 0,
	},
	Expeditions = {
		Active = {},
	},
	UnlockedZones = {},
	LastOffline = 0,
	HasHatchedBefore = false,
}

return {
	Default = Default,
}
