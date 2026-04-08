--!strict
-- Source: Creature_Ranch_Tycoon_Economy.xlsx -> "Stations" sheet.
-- Tier tables are precomputed from TuningConfig.StationCostGrowthFactor /
-- StationOutputGrowthPerTier and stored verbatim so they can be checked directly
-- against the spreadsheet.

export type StationName = "Hatchery" | "Pasture" | "Refinery" | "Market" | "Silo"

export type StationTier = {
	Tier: number,
	UpgradeCost: number,
	CumulativeCost: number,
	OutputMult: number,
	Slots: number,
}

export type StationEntry = {
	BaseCost: number,
	BaseSlots: number,
	Tiers: { StationTier },
}

local function buildTiers(rows: { { number } }): { StationTier }
	local tiers = {}
	for _, row in rows do
		table.insert(tiers, {
			Tier = row[1],
			UpgradeCost = row[2],
			CumulativeCost = row[3],
			OutputMult = row[4],
			Slots = row[5],
		})
	end
	return tiers
end

local StationConfig: { [StationName]: StationEntry } = {
	Hatchery = {
		BaseCost = 50,
		BaseSlots = 1,
		Tiers = buildTiers({
			{ 1, 50, 50, 1, 1 },
			{ 2, 80, 130, 1.15, 1 },
			{ 3, 128, 258, 1.3225, 2 },
			{ 4, 204.8, 462.8, 1.520875, 2 },
			{ 5, 327.68, 790.48, 1.74900625, 3 },
			{ 6, 524.288, 1314.768, 2.0113571875, 3 },
			{ 7, 838.8608, 2153.6288, 2.313060765625, 4 },
			{ 8, 1342.17728, 3495.80608, 2.66001988046875, 4 },
		}),
	},
	Pasture = {
		BaseCost = 40,
		BaseSlots = 2,
		Tiers = buildTiers({
			{ 1, 40, 40, 1, 2 },
			{ 2, 64, 104, 1.15, 2 },
			{ 3, 102.4, 206.4, 1.3225, 3 },
			{ 4, 163.84, 370.24, 1.520875, 3 },
			{ 5, 262.144, 632.384, 1.74900625, 4 },
			{ 6, 419.4304, 1051.8144, 2.0113571875, 4 },
			{ 7, 671.08864, 1722.90304, 2.313060765625, 5 },
			{ 8, 1073.741824, 2796.644864, 2.66001988046875, 5 },
		}),
	},
	Refinery = {
		BaseCost = 60,
		BaseSlots = 2,
		Tiers = buildTiers({
			{ 1, 60, 60, 1, 2 },
			{ 2, 96, 156, 1.15, 2 },
			{ 3, 153.6, 309.6, 1.3225, 3 },
			{ 4, 245.76, 555.36, 1.520875, 3 },
			{ 5, 393.216, 948.576, 1.74900625, 4 },
			{ 6, 629.1456, 1577.7216, 2.0113571875, 4 },
			{ 7, 1006.63296, 2584.35456, 2.313060765625, 5 },
			{ 8, 1610.612736, 4194.967296, 2.66001988046875, 5 },
		}),
	},
	Market = {
		BaseCost = 45,
		BaseSlots = 2,
		Tiers = buildTiers({
			{ 1, 45, 45, 1, 2 },
			{ 2, 72, 117, 1.15, 2 },
			{ 3, 115.2, 232.2, 1.3225, 3 },
			{ 4, 184.32, 416.52, 1.520875, 3 },
			{ 5, 294.912, 711.432, 1.74900625, 4 },
			{ 6, 471.8592, 1183.2912, 2.0113571875, 4 },
			{ 7, 754.97472, 1938.26592, 2.313060765625, 5 },
			{ 8, 1207.959552, 3146.225472, 2.66001988046875, 5 },
		}),
	},
	Silo = {
		BaseCost = 35,
		BaseSlots = 1,
		Tiers = buildTiers({
			{ 1, 35, 35, 1, 1 },
			{ 2, 56, 91, 1.15, 1 },
			{ 3, 89.6, 180.6, 1.3225, 2 },
			{ 4, 143.36, 323.96, 1.520875, 2 },
			{ 5, 229.376, 553.336, 1.74900625, 3 },
			{ 6, 367.0016, 920.3376, 2.0113571875, 3 },
			{ 7, 587.20256, 1507.54016, 2.313060765625, 4 },
			{ 8, 939.524096, 2447.064256, 2.66001988046875, 4 },
		}),
	},
}

return StationConfig
