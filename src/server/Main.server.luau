--!strict
-- Server entry point. Synced to ServerScriptService.Server.Main by Rojo.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Greeting = require(Shared:WaitForChild("Greeting"))

print(Greeting.make("serve"))
