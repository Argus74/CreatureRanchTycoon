--!strict
-- Source: Creature_Ranch_Tycoon_Economy.xlsx -> "Rebirth" sheet.
-- Precomputed from TuningConfig.RebirthCostGrowth / RebirthMultiplierPerLevel /
-- RebirthBaseCost; stored verbatim here (rather than recomputed) so this table can be
-- checked directly against the spreadsheet. Extend following the same growth factors
-- if/when levels beyond 10 are needed.

export type RebirthLevelEntry = {
	Level: number,
	Cost: number, -- lifetime Ranch Value required to reach this level
	CumulativeMultiplier: number, -- compounding production multiplier at this level
	PrestigeCurrencyReward: number, -- prestige currency granted for reaching this level
}

local RebirthConfig: { RebirthLevelEntry } = {
	{ Level = 0, Cost = 0, CumulativeMultiplier = 1, PrestigeCurrencyReward = 0 },
	{ Level = 1, Cost = 2200, CumulativeMultiplier = 1.25, PrestigeCurrencyReward = 46 },
	{ Level = 2, Cost = 4840, CumulativeMultiplier = 1.5625, PrestigeCurrencyReward = 69 },
	{ Level = 3, Cost = 10648, CumulativeMultiplier = 1.953125, PrestigeCurrencyReward = 103 },
	{ Level = 4, Cost = 23425.6, CumulativeMultiplier = 2.44140625, PrestigeCurrencyReward = 153 },
	{ Level = 5, Cost = 51536.32, CumulativeMultiplier = 3.0517578125, PrestigeCurrencyReward = 227 },
	{ Level = 6, Cost = 113379.904, CumulativeMultiplier = 3.814697265625, PrestigeCurrencyReward = 336 },
	{ Level = 7, Cost = 249435.7888, CumulativeMultiplier = 4.76837158203125, PrestigeCurrencyReward = 499 },
	{ Level = 8, Cost = 548758.73536, CumulativeMultiplier = 5.9604644775390625, PrestigeCurrencyReward = 740 },
	{ Level = 9, Cost = 1207269.217792, CumulativeMultiplier = 7.450580596923828, PrestigeCurrencyReward = 1098 },
	{ Level = 10, Cost = 2655992.2791424, CumulativeMultiplier = 9.313225746154785, PrestigeCurrencyReward = 1629 },
}

return RebirthConfig
