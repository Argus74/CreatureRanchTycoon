--!strict
-- Shared module. Synced to ReplicatedStorage.Shared.Greeting by Rojo.

local Greeting = {}

function Greeting.make(side: string): string
	return `Hello from the {side}!`
end

return Greeting
