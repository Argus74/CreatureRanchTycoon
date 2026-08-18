--!strict
-- The central exploration zone shown between all player plots. The 3D theme models live
-- in ServerStorage.ExplorationZoneThemes (MCP-built, in the .rbxl); shipping an event
-- theme = drop a new Model into that folder and change ActiveTheme here. The zone's
-- world position comes from the Workspace.ExplorationZoneAnchor part (plot-anchor
-- convention), not from config.

export type ExplorationZoneConfig = {
	ActiveTheme: string, -- Model name inside ServerStorage.ExplorationZoneThemes
	DisplayMarkerName: string, -- invisible part inside the theme model; creatures circle it
	DisplayRadius: number, -- studs from the marker at which expedition creatures stand
}

local config: ExplorationZoneConfig = {
	ActiveTheme = "VerdantShrine",
	DisplayMarkerName = "CreatureDisplayMarker",
	DisplayRadius = 14,
}

return config
