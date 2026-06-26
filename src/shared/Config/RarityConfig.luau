--!strict
-- Source: Creature_Ranch_Tycoon_Economy.xlsx -> "Assumptions" sheet, Rarity Table.

export type RarityName = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary"

export type RarityEntry = {
	OutputMult: number,
	BaseTradeValue: number,
	DisplayScale: number, -- Model:ScaleTo factor for the 3D creature display (Phase 5.1)
}

local RarityConfig: { [RarityName]: RarityEntry } = {
	Common = { OutputMult = 1, BaseTradeValue = 10, DisplayScale = 1 },
	Uncommon = { OutputMult = 3, BaseTradeValue = 40, DisplayScale = 1.1 },
	Rare = { OutputMult = 8, BaseTradeValue = 150, DisplayScale = 1.25 },
	Epic = { OutputMult = 20, BaseTradeValue = 600, DisplayScale = 1.45 },
	Legendary = { OutputMult = 50, BaseTradeValue = 3000, DisplayScale = 1.7 },
}

return RarityConfig
