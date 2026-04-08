--!strict
-- Source: Creature_Ranch_Tycoon_Economy.xlsx -> "Eggs & Hatch Odds" sheet.
-- Each entry's Odds must sum to 1 (mirrors the sheet's "Sum Check" column) — re-verify
-- with a simulated-roll distribution check whenever this table changes.

local RarityConfig = require(script.Parent.RarityConfig)
type RarityName = RarityConfig.RarityName

export type EggName = "BasicEgg" | "RareEgg" | "EpicEgg"

export type EggEntry = {
	DisplayName: string,
	CostEssence: number,
	Odds: { [RarityName]: number },
	ExpectedTradeValue: number,
}

local EggConfig: { [EggName]: EggEntry } = {
	BasicEgg = {
		DisplayName = "Basic Egg",
		CostEssence = 20,
		Odds = {
			Common = 0.7,
			Uncommon = 0.25,
			Rare = 0.045,
			Epic = 0.005,
			Legendary = 0,
		},
		ExpectedTradeValue = 26.75,
	},
	RareEgg = {
		DisplayName = "Rare Egg",
		CostEssence = 150,
		Odds = {
			Common = 0.35,
			Uncommon = 0.4,
			Rare = 0.2,
			Epic = 0.045,
			Legendary = 0.005,
		},
		ExpectedTradeValue = 91.5,
	},
	EpicEgg = {
		DisplayName = "Epic Egg",
		CostEssence = 600,
		Odds = {
			Common = 0.05,
			Uncommon = 0.25,
			Rare = 0.45,
			Epic = 0.22,
			Legendary = 0.03,
		},
		ExpectedTradeValue = 300,
	},
}

return EggConfig
