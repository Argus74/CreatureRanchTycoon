--!strict
-- Source: Creature_Ranch_Tycoon_Economy.xlsx -> "Assumptions" sheet, Rarity Table.

export type RarityName = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"

export type RarityEntry = {
	OutputMult: number,
	BaseTradeValue: number,
}

local RarityConfig: { [RarityName]: RarityEntry } = {
	Common = { OutputMult = 1, BaseTradeValue = 10 },
	Uncommon = { OutputMult = 3, BaseTradeValue = 40 },
	Rare = { OutputMult = 8, BaseTradeValue = 150 },
	Epic = { OutputMult = 20, BaseTradeValue = 600 },
	Legendary = { OutputMult = 50, BaseTradeValue = 3000 },
}

return RarityConfig
