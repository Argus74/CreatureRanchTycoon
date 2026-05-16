--!strict
-- Fixed-timestep server tick loop. Phase 0 ships this with zero handlers registered --
-- it exists purely as the extension point Phase 1's production math will plug into via
-- RegisterHandler. The accumulator pattern (not bare task.wait) keeps the average tick
-- rate locked to TuningConfig.TickRate regardless of frame-rate variance.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ProfileTemplate = require(script.Parent.Parent.PlayerData.ProfileTemplate)
local TuningConfig = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("TuningConfig")
)

type Profile = ProfileTemplate.Profile

export type TickHandler = (player: Player, profile: Profile, dt: number) -> ()

local handlers: { TickHandler } = {}

local function runOneTick(dt: number)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile == nil then
			continue
		end

		for index, handler in handlers do
			local ok, err = pcall(handler, player, profile, dt)
			if not ok then
				warn(string.format("[TickService] handler #%d errored for %s: %s", index, player.Name, tostring(err)))
			end
		end
	end
end

local TickService = {}

function TickService.RegisterHandler(handler: TickHandler)
	table.insert(handlers, handler)
end

function TickService.Init()
	local accumulated = 0

	RunService.Heartbeat:Connect(function(dt: number)
		accumulated += dt

		local tickRate = TuningConfig.TickRate
		while accumulated >= tickRate do
			runOneTick(tickRate)
			accumulated -= tickRate
		end
	end)
end

return TickService
