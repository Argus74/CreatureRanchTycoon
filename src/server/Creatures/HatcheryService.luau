--!strict
-- Spend Essence -> roll an egg's rarity odds -> grant a creature of that rarity (Phase 3).
-- rollRarity/pickCreatureOfRarity are pure functions over config data only (no profile
-- dependency), so a verification pass can re-run the identical algorithm standalone
-- against the real EggConfig/CreatureConfig without needing the live server module.

local HttpService = game:GetService("HttpService")

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local CreatureConfig = require(Config:WaitForChild("CreatureConfig"))
local EggConfig = require(Config:WaitForChild("EggConfig"))
local RarityConfig = require(Config:WaitForChild("RarityConfig"))
type EggName = EggConfig.EggName
type CreatureEntry = CreatureConfig.CreatureEntry
type RarityName = RarityConfig.RarityName

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ValidatedRemote = require(script.Parent.Parent.Net.ValidatedRemote)

local RARITY_ORDER: { RarityName } = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }

local function rollRarity(eggName: EggName): RarityName
	local roll = math.random()
	local cumulative = 0
	for _, rarity in RARITY_ORDER do
		cumulative += EggConfig[eggName].Odds[rarity]
		if roll < cumulative then
			return rarity
		end
	end
	return RARITY_ORDER[#RARITY_ORDER] -- float-rounding fallback
end

local function pickCreatureOfRarity(rarity: RarityName): CreatureEntry
	local matches = {}
	for _, entry in CreatureConfig do
		if entry.Rarity == rarity then
			table.insert(matches, entry)
		end
	end
	return matches[math.random(1, #matches)]
end

-- Bootstrap fix: a fresh player is granted exactly enough Essence for one egg (see
-- PlayerDataService) but owns no Refiner, so without this guarantee they could roll a
-- non-Refiner and be soft-locked with no way to ever produce more Essence. Filtered by
-- affinity, not a hardcoded SpeciesId, so it stays correct if more Common Refiners are
-- ever added (currently resolves to Pebblepup).
local function pickGuaranteedStarterRefiner(): CreatureEntry
	local matches = {}
	for _, entry in CreatureConfig do
		if entry.Rarity == "Common" and entry.Affinity == "Refiner" then
			table.insert(matches, entry)
		end
	end
	return matches[math.random(1, #matches)]
end

type HatchArgs = { EggName: EggName }

local function validateHatch(player: Player, eggName: any): (boolean, HatchArgs?)
	if typeof(eggName) ~= "string" or EggConfig[eggName :: EggName] == nil then
		return false
	end

	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end

	if profile.Currencies.Essence < EggConfig[eggName :: EggName].CostEssence then
		return false -- can't afford this egg
	end

	return true, { EggName = eggName :: EggName }
end

local HatcheryService = {}

function HatcheryService.Init()
	ValidatedRemote.BindFunction(
		"HatchEgg",
		validateHatch,
		{ MaxCalls = 5, WindowSeconds = 1 },
		function(player: Player, sanitized: HatchArgs)
			local profile = PlayerDataService.GetProfile(player)
			if profile == nil then
				return nil
			end

			profile.Currencies.Essence -= EggConfig[sanitized.EggName].CostEssence

			local creature: CreatureEntry
			if not profile.HasHatchedBefore then
				creature = pickGuaranteedStarterRefiner()
				profile.HasHatchedBefore = true
			else
				local rarity = rollRarity(sanitized.EggName)
				creature = pickCreatureOfRarity(rarity)
			end

			local uid = HttpService:GenerateGUID(false)
			profile.Creatures[uid] = {
				SpeciesId = creature.Id,
				Rarity = creature.Rarity,
				TraitState = {},
			}

			return { Uid = uid, SpeciesId = creature.Id, Rarity = creature.Rarity }
		end
	)
end

return HatcheryService
