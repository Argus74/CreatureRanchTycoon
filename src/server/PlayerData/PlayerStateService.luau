--!strict
-- Read-only snapshot of a player's own state for client UI (Phase 3). Joins live Profile
-- fields with static Config data the client needs for display (creature Name/Affinity,
-- station Slots/OutputMult/next-tier cost) that isn't itself stored in the profile.

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local CreatureConfig = require(Config:WaitForChild("CreatureConfig"))
local StationConfig = require(Config:WaitForChild("StationConfig"))
type CreatureEntry = CreatureConfig.CreatureEntry

local PlayerDataService = require(script.Parent.PlayerDataService)
local ValidatedRemote = require(script.Parent.Parent.Net.ValidatedRemote)
local CreatureLocks = require(script.Parent.Parent.Creatures.CreatureLocks)

local function findCreatureConfig(speciesId: number): CreatureEntry?
	for _, entry in CreatureConfig do
		if entry.Id == speciesId then
			return entry
		end
	end
	return nil
end

local function validateGetState(player: Player): boolean
	return PlayerDataService.GetProfile(player) ~= nil
end

local PlayerStateService = {}

function PlayerStateService.Init()
	ValidatedRemote.BindFunction("GetPlayerState", validateGetState, { MaxCalls = 5, WindowSeconds = 1 }, function(player: Player)
		local profile = PlayerDataService.GetProfile(player)
		if profile == nil then
			return nil
		end

		local stations = {}
		for name, station in profile.Stations do
			local tiers = StationConfig[name].Tiers
			local nextTier = tiers[station.Tier + 1]
			stations[name] = {
				Tier = station.Tier,
				Slots = tiers[station.Tier].Slots,
				OutputMult = tiers[station.Tier].OutputMult,
				NextUpgradeCost = nextTier and nextTier.UpgradeCost or nil,
				AssignedCreatures = station.AssignedCreatures,
			}
		end

		local creatures = {}
		for uid, record in profile.Creatures do
			local creatureConfig = findCreatureConfig(record.SpeciesId)
			creatures[uid] = {
				SpeciesId = record.SpeciesId,
				Rarity = record.Rarity,
				Name = creatureConfig and creatureConfig.Name,
				Affinity = creatureConfig and creatureConfig.Affinity,
				OnExpedition = CreatureLocks.IsOnExpedition(profile, uid),
			}
		end

		-- RemainingSeconds/Ready are server-computed so the client never does os.time()
		-- clock math against server wall-clock skew.
		local now = os.time()
		local expeditions = {}
		for expeditionId, run in profile.Expeditions.Active do
			expeditions[expeditionId] = {
				ExpeditionId = run.ExpeditionId,
				CreatureUids = run.CreatureUids,
				EndTime = run.EndTime,
				RemainingSeconds = math.max(0, run.EndTime - now),
				Ready = now >= run.EndTime,
			}
		end

		return {
			Currencies = profile.Currencies,
			Stations = stations,
			Creatures = creatures,
			Expeditions = expeditions,
		}
	end)
end

return PlayerStateService
