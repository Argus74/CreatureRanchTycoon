--!strict
-- Expedition definitions (GDD §7). One active run per entry at a time (keyed by name).
-- Durations/rewards are design values pending real-playtest tuning; the Short tier is
-- deliberately 8 minutes to match the GDD's "come back in 8 minutes" return trigger.
-- CreatureOdds uses the same { [RarityName]: number, sums to 1 } shape as EggConfig.Odds,
-- so the hatch-odds distribution check applies here too whenever these values change.

local RarityConfig = require(script.Parent.RarityConfig)
type RarityName = RarityConfig.RarityName

export type ExpeditionName = "ShortScout" | "DeepTrek" | "GrandVoyage"

export type ExpeditionEntry = {
	DisplayName: string,
	DurationSeconds: number,
	MinCreatures: number,
	MaxCreatures: number,
	Rewards: {
		Berries: number, -- clamped to the Silo cap on claim (expeditions can't bypass the Silo)
		Essence: number,
		Coins: number,
	},
	CreatureChance: number, -- 0..1 probability the claim also grants a creature
	CreatureOdds: { [RarityName]: number },
}

local ExpeditionConfig: { [ExpeditionName]: ExpeditionEntry } = {
	ShortScout = {
		DisplayName = "Meadow Scout",
		DurationSeconds = 480, -- 8 min
		MinCreatures = 1,
		MaxCreatures = 3,
		Rewards = { Berries = 0, Essence = 30, Coins = 150 },
		CreatureChance = 0.05,
		CreatureOdds = {
			Common = 0.8,
			Uncommon = 0.18,
			Rare = 0.02,
			Epic = 0,
			Legendary = 0,
		},
	},
	DeepTrek = {
		DisplayName = "Deepwood Trek",
		DurationSeconds = 1200, -- 20 min
		MinCreatures = 1,
		MaxCreatures = 3,
		Rewards = { Berries = 0, Essence = 150, Coins = 800 },
		CreatureChance = 0.15,
		CreatureOdds = {
			Common = 0.4,
			Uncommon = 0.45,
			Rare = 0.13,
			Epic = 0.02,
			Legendary = 0,
		},
	},
	GrandVoyage = {
		DisplayName = "Spirit Voyage",
		DurationSeconds = 3600, -- 60 min
		MinCreatures = 1,
		MaxCreatures = 3,
		Rewards = { Berries = 0, Essence = 600, Coins = 3000 },
		CreatureChance = 0.35,
		CreatureOdds = {
			Common = 0.1,
			Uncommon = 0.34,
			Rare = 0.4,
			Epic = 0.15,
			Legendary = 0.01,
		},
	},
}

return ExpeditionConfig
