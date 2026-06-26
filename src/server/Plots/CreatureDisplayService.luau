--!strict
-- Renders a player's assigned creatures as 3D models at their plot's stations (Phase 5.1:
-- creatures become visible inhabitants of the ranch). Stateless like StationVisualsService:
-- callers pass the plot + profile; nothing is cached here.
--
-- Designer contract (no code changes needed per creature):
--   * Display models live in ReplicatedStorage.CreatureModels (outside the Rojo tree, like
--     Remotes). A creature uses the Model whose name matches CreatureEntry.ModelName (or
--     CreatureEntry.Name when ModelName is unset); "DefaultCreature" is the fallback.
--   * Each assignable station model in RanchPlotTemplate holds an invisible part named
--     "CreatureStand", top flush with ground, front facing the plot walkway. Assigned
--     creatures line up in a centered row along its right axis.
-- Every missing asset degrades to a warn, so code can ship before assets exist.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local CreatureConfig = require(Config:WaitForChild("CreatureConfig"))
local RarityConfig = require(Config:WaitForChild("RarityConfig"))
local ProfileTemplate = require(script.Parent.Parent.PlayerData.ProfileTemplate)

type CreatureEntry = CreatureConfig.CreatureEntry
type CreatureRecord = ProfileTemplate.CreatureRecord
type Profile = ProfileTemplate.Profile

-- Mirrors AssignmentService.STATION_AFFINITY's keys (the assignability gate). Kept as a
-- local constant because requiring AssignmentService from here would create a cycle.
local ASSIGNABLE_STATIONS = { "Pasture", "Refinery", "Market" }

local SPACING = 6 -- studs between creatures in a station's display row
local DISPLAY_TAG = "CreatureDisplay"

local warnedOnce: { [string]: boolean } = {}
local function warnOnce(key: string, message: string)
	if not warnedOnce[key] then
		warnedOnce[key] = true
		warn(message)
	end
end

local function findCreatureConfig(speciesId: number): CreatureEntry?
	for _, entry in CreatureConfig do
		if entry.Id == speciesId then
			return entry
		end
	end
	return nil
end

local function findModelTemplate(entry: CreatureEntry): Model?
	local modelsFolder = ReplicatedStorage:FindFirstChild("CreatureModels")
	if modelsFolder == nil then
		warnOnce("CreatureModels", "CreatureDisplayService: ReplicatedStorage.CreatureModels is missing; creature displays disabled")
		return nil
	end

	local modelName = entry.ModelName or entry.Name
	local model = modelsFolder:FindFirstChild(modelName)
	if model == nil or not model:IsA("Model") then
		warnOnce("model:" .. modelName, `CreatureDisplayService: no model "{modelName}" in CreatureModels; using DefaultCreature`)
		model = modelsFolder:FindFirstChild("DefaultCreature")
	end
	if model == nil or not model:IsA("Model") then
		warnOnce("DefaultCreature", "CreatureDisplayService: DefaultCreature fallback model is missing")
		return nil
	end
	return model :: Model
end

-- Clones live under plot.CreatureDisplays.<StationName>, deliberately OUTSIDE the station
-- model subtrees so StationVisualsService's MinTier descendant scan never touches them.
local function getStationDisplayFolder(plot: Model, stationName: string): Folder
	local displays = plot:FindFirstChild("CreatureDisplays")
	if displays == nil then
		displays = Instance.new("Folder")
		displays.Name = "CreatureDisplays"
		displays.Parent = plot
	end
	local stationFolder = displays:FindFirstChild(stationName)
	if stationFolder == nil then
		stationFolder = Instance.new("Folder")
		stationFolder.Name = stationName
		stationFolder.Parent = displays
	end
	return stationFolder :: Folder
end

local CreatureDisplayService = {}

function CreatureDisplayService.RefreshStation(
	plot: Model,
	stationName: string,
	assignedUids: { string },
	creatures: { [string]: CreatureRecord }
)
	local displayFolder = getStationDisplayFolder(plot, stationName)
	displayFolder:ClearAllChildren()

	local station = plot:FindFirstChild(stationName)
	local stand = station and station:FindFirstChild("CreatureStand")
	if stand == nil or not stand:IsA("BasePart") then
		warnOnce("stand:" .. stationName, `CreatureDisplayService: {stationName} has no CreatureStand part; skipping its display`)
		return
	end

	local count = #assignedUids
	for index, uid in assignedUids do
		local record = creatures[uid]
		local entry = record and findCreatureConfig(record.SpeciesId)
		if entry == nil then
			warnOnce("species:" .. tostring(record and record.SpeciesId), "CreatureDisplayService: unknown SpeciesId; skipping a creature display")
			continue
		end

		local template = findModelTemplate(entry)
		if template == nil then
			continue
		end

		local clone = template:Clone()
		clone.Name = entry.Name
		clone:SetAttribute("Uid", uid)
		clone:SetAttribute("SpeciesId", entry.Id)
		CollectionService:AddTag(clone, DISPLAY_TAG)
		for _, descendant in clone:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.CanQuery = false
			end
		end
		clone:ScaleTo(RarityConfig[entry.Rarity].DisplayScale)

		-- Centered row along the stand's right axis; the stand's front faces the plot
		-- walkway at build time, so the clone inherits a correct facing for free.
		local xOffset = (index - (count + 1) / 2) * SPACING
		local extents = clone:GetExtentsSize()
		clone:PivotTo(stand.CFrame * CFrame.new(xOffset, stand.Size.Y / 2 + extents.Y / 2, 0))
		clone.Parent = displayFolder
	end
end

function CreatureDisplayService.RefreshAssignable(plot: Model, profile: Profile)
	for _, stationName in ASSIGNABLE_STATIONS do
		local station = profile.Stations[stationName :: any]
		if station then
			CreatureDisplayService.RefreshStation(plot, stationName, station.AssignedCreatures, profile.Creatures)
		end
	end
end

return CreatureDisplayService
