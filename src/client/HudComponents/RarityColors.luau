--!strict
-- Shared rarity -> color lookup for HUD panels and hatch VFX.

local Colors: { [string]: Color3 } = {
	Common = Color3.fromRGB(156, 163, 175),
	Uncommon = Color3.fromRGB(34, 197, 94),
	Rare = Color3.fromRGB(59, 130, 246),
	Epic = Color3.fromRGB(168, 85, 247),
	Legendary = Color3.fromRGB(245, 158, 11),
}
local Default = Color3.fromRGB(100, 100, 100)

local RarityColors = {}

function RarityColors.get(rarity: string?): Color3
	if rarity == nil then
		return Default
	end
	return Colors[rarity] or Default
end

return RarityColors
