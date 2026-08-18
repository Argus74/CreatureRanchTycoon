--!strict
-- Timed expeditions (GDD §7): send 1-3 creatures away for a duration, claim rewards when
-- the wall-clock timer ends -- online or offline, since EndTime is baked at start and
-- claiming is a pure os.time() comparison. The risk/reward dial is opportunity cost, not
-- failure: creatures on expeditions are pulled off their stations and can't be reassigned
-- until claimed. One active run per expedition type (Active is keyed by ExpeditionId).

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local ExpeditionConfig = require(Config:WaitForChild("ExpeditionConfig"))
local TuningConfig = require(Config:WaitForChild("TuningConfig"))

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ProfileTemplate = require(script.Parent.Parent.PlayerData.ProfileTemplate)
local ValidatedRemote = require(script.Parent.Parent.Net.ValidatedRemote)
local CreatureLocks = require(script.Parent.Parent.Creatures.CreatureLocks)
local CreatureRollHelpers = require(script.Parent.Parent.Creatures.CreatureRollHelpers)
local CreatureModelResolver = require(script.Parent.Parent.Creatures.CreatureModelResolver)
local ProductionService = require(script.Parent.Parent.Production.ProductionService)
local PlotService = require(script.Parent.Parent.Plots.PlotService)
local CreatureDisplayService = require(script.Parent.Parent.Plots.CreatureDisplayService)
local ExpeditionZoneService = require(script.Parent.ExpeditionZoneService)

type Profile = ProfileTemplate.Profile
type ExpeditionName = ExpeditionConfig.ExpeditionName

-- Explorer/Hybrid members speed the run up; other affinities are allowed but contribute
-- nothing (GDD: any 1-3 creatures, Explorers make it faster -- sending producers is the
-- risk/reward tradeoff). Pure over profile+config so verification can replay it.
-- Stormwyrm's "boosts rare-find" is a Phase-2 trait stub; when traits land, it would
-- shift the CreatureOdds here.
local function computeEffectiveDuration(profile: Profile, entry: ExpeditionConfig.ExpeditionEntry, creatureUids: { string }): number
	local speedBonus = 0
	for _, uid in creatureUids do
		local record = profile.Creatures[uid]
		local creature = record and CreatureModelResolver.FindCreatureConfig(record.SpeciesId)
		if creature and (creature.Affinity == "Explorer" or creature.Affinity == "Hybrid") then
			speedBonus += creature.Power * TuningConfig.BaseExploreSpeedBonus
		end
	end
	return entry.DurationSeconds / (1 + speedBonus)
end

type StartArgs = { ExpeditionId: ExpeditionName, CreatureUids: { string } }

local function validateStart(player: Player, expeditionId: any, creatureUids: any): (boolean, StartArgs?)
	if typeof(expeditionId) ~= "string" or typeof(creatureUids) ~= "table" then
		return false
	end

	local entry = ExpeditionConfig[expeditionId :: ExpeditionName]
	if entry == nil then
		return false
	end

	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end

	if profile.Expeditions.Active[expeditionId] ~= nil then
		return false -- this expedition type already has a run out
	end

	-- Sanitize: must be a deduped array of strings, each an owned, free creature.
	local uids: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, uid in creatureUids :: { any } do
		if typeof(uid) ~= "string" or seen[uid] then
			return false
		end
		seen[uid] = true
		if profile.Creatures[uid] == nil then
			return false -- ownership check
		end
		if CreatureLocks.IsOnExpedition(profile, uid) then
			return false -- already out on another expedition
		end
		table.insert(uids, uid)
	end

	if #uids < entry.MinCreatures or #uids > entry.MaxCreatures then
		return false
	end

	return true, { ExpeditionId = expeditionId :: ExpeditionName, CreatureUids = uids }
end

type ClaimArgs = { ExpeditionId: ExpeditionName }

local function validateClaim(player: Player, expeditionId: any): (boolean, ClaimArgs?)
	if typeof(expeditionId) ~= "string" then
		return false
	end

	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end

	local run = profile.Expeditions.Active[expeditionId]
	if run == nil then
		return false
	end

	if os.time() < run.EndTime then
		return false -- still out; no early claims
	end

	return true, { ExpeditionId = expeditionId :: ExpeditionName }
end

local ExpeditionService = {}

function ExpeditionService.Init()
	ValidatedRemote.BindFunction(
		"StartExpedition",
		validateStart,
		{ MaxCalls = 5, WindowSeconds = 1 },
		function(player: Player, sanitized: StartArgs)
			local profile = PlayerDataService.GetProfile(player)
			if profile == nil then
				return nil
			end

			-- The tie-up: pull each creature off its station; production drops immediately.
			for _, uid in sanitized.CreatureUids do
				CreatureLocks.RemoveFromAllStations(profile, uid)
			end

			local entry = ExpeditionConfig[sanitized.ExpeditionId]
			local now = os.time()
			local endTime = now + computeEffectiveDuration(profile, entry, sanitized.CreatureUids)
			profile.Expeditions.Active[sanitized.ExpeditionId] = {
				ExpeditionId = sanitized.ExpeditionId,
				CreatureUids = sanitized.CreatureUids,
				StartTime = now,
				EndTime = endTime,
			}

			local plot = PlotService.GetPlot(player)
			if plot then
				CreatureDisplayService.RefreshAssignable(plot, profile) -- creatures visibly leave
			end
			ExpeditionZoneService.RefreshPlayer(player, profile) -- ...and appear at the shrine

			return { EndTime = endTime }
		end
	)

	ValidatedRemote.BindFunction(
		"ClaimExpedition",
		validateClaim,
		{ MaxCalls = 5, WindowSeconds = 1 },
		function(player: Player, sanitized: ClaimArgs)
			local profile = PlayerDataService.GetProfile(player)
			if profile == nil then
				return nil
			end

			local entry = ExpeditionConfig[sanitized.ExpeditionId]

			-- Berries clamp to the Silo cap: expeditions must not become a Silo bypass.
			profile.Currencies.Berries = math.min(
				profile.Currencies.Berries + entry.Rewards.Berries,
				ProductionService.SiloCapacity(profile)
			)
			profile.Currencies.Essence += entry.Rewards.Essence
			profile.Currencies.Coins += entry.Rewards.Coins

			local grantedCreature = nil
			if math.random() < entry.CreatureChance then
				local rarity = CreatureRollHelpers.RollRarity(entry.CreatureOdds)
				local creature = CreatureRollHelpers.PickCreatureOfRarity(rarity)
				local uid = CreatureRollHelpers.GrantCreature(profile, creature)
				grantedCreature = { Uid = uid, SpeciesId = creature.Id, Rarity = creature.Rarity }
			end

			profile.Expeditions.Active[sanitized.ExpeditionId] = nil
			ExpeditionZoneService.RefreshPlayer(player, profile) -- creatures come home (unassigned)

			return { Rewards = entry.Rewards, Creature = grantedCreature }
		end
	)
end

return ExpeditionService
