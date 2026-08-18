--!strict
-- Resolves a creature record to a display-ready 3D model clone, extracted from
-- CreatureDisplayService so the central exploration zone display shares the exact same
-- model lookup, fallback, and clone hygiene. Leaf module: configs + ProfileTemplate only.
--
-- Designer contract (unchanged): models live in ReplicatedStorage.CreatureModels, looked
-- up by CreatureEntry.ModelName (or Name when unset); "DefaultCreature" is the fallback.
-- Every missing asset degrades to a warn-once + nil.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local CreatureConfig = require(Config:WaitForChild("CreatureConfig"))
local RarityConfig = require(Config:WaitForChild("RarityConfig"))
local ProfileTemplate = require(script.Parent.Parent.PlayerData.ProfileTemplate)

type CreatureEntry = CreatureConfig.CreatureEntry
type CreatureRecord = ProfileTemplate.CreatureRecord

local DISPLAY_TAG = "CreatureDisplay"

local warnedOnce: { [string]: boolean } = {}
local function warnOnce(key: string, message: string)
	if not warnedOnce[key] then
		warnedOnce[key] = true
		warn(message)
	end
end

local CreatureModelResolver = {}

function CreatureModelResolver.FindCreatureConfig(speciesId: number): CreatureEntry?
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
		warnOnce("CreatureModels", "CreatureModelResolver: ReplicatedStorage.CreatureModels is missing; creature displays disabled")
		return nil
	end

	local modelName = entry.ModelName or entry.Name
	local model = modelsFolder:FindFirstChild(modelName)
	if model == nil or not model:IsA("Model") then
		warnOnce("model:" .. modelName, `CreatureModelResolver: no model "{modelName}" in CreatureModels; using DefaultCreature`)
		model = modelsFolder:FindFirstChild("DefaultCreature")
	end
	if model == nil or not model:IsA("Model") then
		warnOnce("DefaultCreature", "CreatureModelResolver: DefaultCreature fallback model is missing")
		return nil
	end
	return model :: Model
end

-- Returns an unparented, display-ready clone (anchored, non-collide, rarity-scaled,
-- tagged, Uid/SpeciesId attributes set), or nil if the record/assets can't resolve.
function CreatureModelResolver.BuildDisplayClone(uid: string, record: CreatureRecord): Model?
	local entry = CreatureModelResolver.FindCreatureConfig(record.SpeciesId)
	if entry == nil then
		warnOnce("species:" .. tostring(record.SpeciesId), "CreatureModelResolver: unknown SpeciesId; skipping a creature display")
		return nil
	end

	local template = findModelTemplate(entry)
	if template == nil then
		return nil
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
	clone:ScaleTo(RarityConfig[record.Rarity].DisplayScale)
	return clone
end

return CreatureModelResolver
