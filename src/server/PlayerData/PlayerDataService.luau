--!strict
-- Owns the player profile lifecycle: load on join, save on leave, release on shutdown.
-- This is the seam the "Server framework" checklist section (single authoritative
-- player-state container) builds on next — kept deliberately minimal for now.
--
-- Autosave: relies entirely on ProfileService's own built-in periodic autosave; there is
-- intentionally no second hand-rolled save loop here.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local ProfileService = require(script.Parent.Parent.Vendor.ProfileService)
local ProfileTemplate = require(script.Parent.ProfileTemplate)
local CreatureConfig = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("CreatureConfig")
)

type Profile = ProfileTemplate.Profile

-- ProfileService is untyped (vendored, --!nonstrict); `any` is the correct boundary type.
local ProfileStore = ProfileService.GetProfileStore("PlayerData_v1", ProfileTemplate.Default)

local activeProfiles: { [Player]: any } = {}

local PlayerDataService = {}

local function grantStarterCreatureIfNew(profile: any)
	local data = profile.Data :: Profile
	if next(data.Creatures) ~= nil then
		return
	end

	local starter = nil
	for _, creature in CreatureConfig do
		if creature.IsStarter then
			starter = creature
			break
		end
	end
	if not starter then
		return
	end

	local uid = HttpService:GenerateGUID(false)
	data.Creatures[uid] = {
		SpeciesId = starter.Id,
		Rarity = starter.Rarity,
		TraitState = {},
	}
end

local function onPlayerAdded(player: Player)
	local profile = ProfileStore:LoadProfileAsync("Player_" .. player.UserId)
	if profile == nil then
		player:Kick("Failed to load your save data. Please rejoin.")
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile:ListenToRelease(function()
		activeProfiles[player] = nil
		player:Kick("Your save data session ended. Please rejoin.")
	end)

	if player.Parent ~= Players then
		-- Player left before the profile finished loading.
		profile:Release()
		return
	end

	grantStarterCreatureIfNew(profile)
	activeProfiles[player] = profile
end

local function onPlayerRemoving(player: Player)
	local profile = activeProfiles[player]
	if profile == nil then
		return
	end
	(profile.Data :: Profile).LastOffline = os.time()
	profile:Release()
end

function PlayerDataService.GetProfile(player: Player): Profile?
	local profile = activeProfiles[player]
	if profile == nil then
		return nil
	end
	return profile.Data :: Profile
end

function PlayerDataService.WaitForProfile(player: Player): Profile
	while activeProfiles[player] == nil do
		task.wait()
	end
	return (activeProfiles[player].Data) :: Profile
end

function PlayerDataService.Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	game:BindToClose(function()
		if RunService:IsStudio() then
			task.wait(1)
			return
		end

		for player in pairs(activeProfiles) do
			task.spawn(onPlayerRemoving, player)
		end

		while next(activeProfiles) ~= nil do
			task.wait()
		end
	end)
end

return PlayerDataService
