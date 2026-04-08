--!strict
-- Source: Creature_Ranch_Tycoon_Economy.xlsx -> "Assumptions" sheet, "Core Rates" and
-- "Cost & Progression Curves" sections. These are the global levers every other config
-- and the production tick derive from; never hardcode these values elsewhere.

export type TuningConfig = {
	-- Core Rates
	BaseForageRate: number, -- Berries/sec @ Power 1
	BaseRefineThroughput: number, -- Berries refined/sec @ Power 1
	BaseCoinRate: number, -- Coins/sec @ Power 1
	BaseExploreSpeedBonus: number, -- speed bonus per Power
	ConversionRatio: number, -- Berries consumed per 1 Essence produced
	TickRate: number, -- seconds between server production ticks
	TutorialStarterPower: number, -- first-5-minutes starter buff

	-- Cost & Progression Curves
	StationCostGrowthFactor: number, -- geometric growth per station upgrade tier
	StationOutputGrowthPerTier: number, -- output multiplier growth per station upgrade tier
	RebirthCostGrowth: number, -- geometric growth per rebirth level
	RebirthMultiplierPerLevel: number, -- production multiplier gained per rebirth level
	RebirthBaseCost: number, -- Ranch Value cost of the first rebirth

	-- Not in the spreadsheet's "Assumptions" table; taken from the worked example in the
	-- "Production Projection" sheet ("2 hours (offline cap eg.)").
	OfflineEarningsCapSeconds: number,

	-- Not in the spreadsheet either — no absolute Silo capacity is given, only the
	-- per-tier OutputMult in StationConfig.Silo.Tiers. 1000 is a starting design value:
	-- it sits just above the first-session target curve (Onboarding Pacing sheet has a
	-- new player at ~1200 cumulative Berries by t=300s, right as creature #3 unlocks, so
	-- the cap isn't hit before the player has something to spend on) while still being
	-- tight enough at "Mid (balanced)" rates (145.92 Berries/sec) to make Silo upgrades
	-- matter. Multiply by StationConfig.Silo.Tiers[tier].OutputMult for the cap at a
	-- given Silo tier. Re-tune against real playtesting in Phase 1.
	BaseSiloCapacity: number,
}

local TuningConfig: TuningConfig = {
	BaseForageRate = 2,
	BaseRefineThroughput = 4,
	BaseCoinRate = 1,
	BaseExploreSpeedBonus = 0.02,
	ConversionRatio = 4,
	TickRate = 1,
	TutorialStarterPower = 2,

	StationCostGrowthFactor = 1.6,
	StationOutputGrowthPerTier = 0.15,
	RebirthCostGrowth = 2.2,
	RebirthMultiplierPerLevel = 0.25,
	RebirthBaseCost = 1000,

	OfflineEarningsCapSeconds = 7200,

	BaseSiloCapacity = 1000,
}

return TuningConfig
