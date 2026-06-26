--!strict
-- Fire-and-forget UI sound player. Creates a transient Sound instance in SoundService
-- (which makes it 2D / non-positional), plays it, then destroys it on completion.
-- Call sites never need to manage Sound instances themselves.

local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SoundConfig"))

local SoundPlayer = {}

function SoundPlayer.play(soundName: string)
	local assetId = (SoundConfig :: any)[soundName] :: string?
	if not assetId then return end

	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. assetId
	sound.Parent = SoundService
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
end

return SoundPlayer
