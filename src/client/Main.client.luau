--!strict
-- Client entry point. Synced to StarterPlayerScripts.Client.Main by Rojo.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Greeting = require(Shared:WaitForChild("Greeting"))
local Hud = require(script.Parent.Hud)

print(Greeting.make("client"))
Hud.Init()
