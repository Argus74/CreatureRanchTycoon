--!strict
-- THROWAWAY (Phase 1 checklist item): a print-only readout to watch currencies tick
-- while there's no real UI yet. Studio-only. Delete this whole file once Phase 3 ships
-- a real currency HUD -- nothing else depends on it.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local TickService = require(script.Parent.TickService)

local SECONDS_BETWEEN_PRINTS = 5
local lastPrintClock = 0

local DebugCurrencyLogger = {}

function DebugCurrencyLogger.Init()
	if not RunService:IsStudio() then
		return
	end

	TickService.RegisterHandler(function(player: Player, _profile, _dt: number)
		local now = os.clock()
		if now - lastPrintClock < SECONDS_BETWEEN_PRINTS then
			return
		end
		lastPrintClock = now

		local profile = PlayerDataService.GetProfile(player)
		if profile == nil then
			return
		end

		print(string.format(
			"[DebugCurrencyLogger] %s: Berries=%.2f Essence=%.2f Coins=%.2f",
			player.Name,
			profile.Currencies.Berries,
			profile.Currencies.Essence,
			profile.Currencies.Coins
		))
	end)
end

return DebugCurrencyLogger
