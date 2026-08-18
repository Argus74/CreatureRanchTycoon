--!strict
-- Spend Essence -> roll an egg's rarity odds -> grant a creature of that rarity (Phase 3).
-- The roll/grant primitives live in CreatureRollHelpers (shared with expedition rewards);
-- only the egg-specific flow and the guaranteed-starter rule live here.

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local CreatureConfig = require(Config:WaitForChild("CreatureConfig"))
local EggConfig = require(Config:WaitForChild("EggConfig"))
type EggName = EggConfig.EggName
type CreatureEntry = CreatureConfig.CreatureEntry

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ValidatedRemote = require(script.Parent.Parent.Net.ValidatedRemote)
local CreatureRollHelpers = require(script.Parent.CreatureRollHelpers)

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
				local rarity = CreatureRollHelpers.RollRarity(EggConfig[sanitized.EggName].Odds)
				creature = CreatureRollHelpers.PickCreatureOfRarity(rarity)
			end

			local uid = CreatureRollHelpers.GrantCreature(profile, creature)

			return { Uid = uid, SpeciesId = creature.Id, Rarity = creature.Rarity }
		end
	)
end

return HatcheryService
