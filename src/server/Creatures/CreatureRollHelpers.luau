--!strict
-- The weighted rarity roll + creature-granting primitives, extracted from HatcheryService
-- so expedition rewards use the identical algorithm. RollRarity takes an odds *table*
-- (not an egg name) so EggConfig.Odds and ExpeditionConfig.CreatureOdds both feed it.
-- Pure over config data + profile; no service requires (leaf module) — a verification
-- pass can re-run these standalone against the real configs.

local HttpService = game:GetService("HttpService")

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local CreatureConfig = require(Config:WaitForChild("CreatureConfig"))
local RarityConfig = require(Config:WaitForChild("RarityConfig"))
local ProfileTemplate = require(script.Parent.Parent.PlayerData.ProfileTemplate)

type CreatureEntry = CreatureConfig.CreatureEntry
type RarityName = RarityConfig.RarityName
type Profile = ProfileTemplate.Profile

local RARITY_ORDER: { RarityName } = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }

local CreatureRollHelpers = {}

function CreatureRollHelpers.RollRarity(odds: { [RarityName]: number }): RarityName
	local roll = math.random()
	local cumulative = 0
	for _, rarity in RARITY_ORDER do
		cumulative += odds[rarity]
		if roll < cumulative then
			return rarity
		end
	end
	return RARITY_ORDER[#RARITY_ORDER] -- float-rounding fallback
end

function CreatureRollHelpers.PickCreatureOfRarity(rarity: RarityName): CreatureEntry
	local matches = {}
	for _, entry in CreatureConfig do
		if entry.Rarity == rarity then
			table.insert(matches, entry)
		end
	end
	return matches[math.random(1, #matches)]
end

-- Inserts a new creature record into the profile and returns its uid.
function CreatureRollHelpers.GrantCreature(profile: Profile, entry: CreatureEntry): string
	local uid = HttpService:GenerateGUID(false)
	profile.Creatures[uid] = {
		SpeciesId = entry.Id,
		Rarity = entry.Rarity,
		TraitState = {},
	}
	return uid
end

return CreatureRollHelpers
