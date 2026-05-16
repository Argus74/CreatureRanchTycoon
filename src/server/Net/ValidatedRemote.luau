--!strict
-- The only module permitted to call Remotes.GetRemoteEvent/GetRemoteFunction server-side.
-- Every bind requires a validate function and a rate limit as positional arguments --
-- there is no overload that skips them, so a remote cannot be wired up unvalidated.

local Players = game:GetService("Players")

local Remotes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Net"):WaitForChild("Remotes"))

export type RateLimitConfig = {
	MaxCalls: number,
	WindowSeconds: number,
}

export type ValidateEventFn = (player: Player, ...any) -> boolean
export type ValidateFunctionFn = (player: Player, ...any) -> (boolean, any?)

type Bucket = {
	count: number,
	windowStart: number,
}

local buckets: { [Player]: { [string]: Bucket } } = {}

local function checkRateLimit(player: Player, name: string, rateLimit: RateLimitConfig): boolean
	local playerBuckets = buckets[player]
	if playerBuckets == nil then
		playerBuckets = {}
		buckets[player] = playerBuckets
	end

	local bucket = playerBuckets[name]
	local now = os.clock()
	if bucket == nil or now - bucket.windowStart >= rateLimit.WindowSeconds then
		bucket = { count = 0, windowStart = now }
		playerBuckets[name] = bucket
	end

	bucket.count += 1
	return bucket.count <= rateLimit.MaxCalls
end

local ValidatedRemote = {}

function ValidatedRemote.BindEvent(
	name: string,
	validate: ValidateEventFn,
	rateLimit: RateLimitConfig,
	handler: (player: Player, ...any) -> ()
)
	local remote = Remotes.GetRemoteEvent(name)
	remote.OnServerEvent:Connect(function(player: Player, ...)
		if not checkRateLimit(player, name, rateLimit) then
			warn(string.format("[ValidatedRemote] rate-limited %s on %s", player.Name, name))
			return
		end

		if not validate(player, ...) then
			warn(string.format("[ValidatedRemote] validation failed for %s on %s", player.Name, name))
			-- Escalation hook: a repeated-violation counter could kick past a threshold here.
			-- Not built in Phase 0 -- no real gameplay remote exists yet to size it against.
			return
		end

		handler(player, ...)
	end)
end

function ValidatedRemote.BindFunction(
	name: string,
	validate: ValidateFunctionFn,
	rateLimit: RateLimitConfig,
	handler: (player: Player, sanitizedArgs: any) -> any
)
	local remote = Remotes.GetRemoteFunction(name)
	remote.OnServerInvoke = function(player: Player, ...)
		if not checkRateLimit(player, name, rateLimit) then
			warn(string.format("[ValidatedRemote] rate-limited %s on %s", player.Name, name))
			return nil
		end

		local ok, sanitized = validate(player, ...)
		if not ok then
			warn(string.format("[ValidatedRemote] validation failed for %s on %s", player.Name, name))
			return nil
		end

		return handler(player, sanitized)
	end
end

function ValidatedRemote.Init()
	Players.PlayerRemoving:Connect(function(player: Player)
		buckets[player] = nil
	end)
end

return ValidatedRemote
