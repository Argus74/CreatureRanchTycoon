--!strict
-- Client entry point. Synced to StarterPlayerScripts.Client.Main by Rojo.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Greeting = require(Shared:WaitForChild("Greeting"))

print(Greeting.make("client"))
