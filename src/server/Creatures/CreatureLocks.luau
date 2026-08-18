--!strict
-- Pure profile queries/mutations about where a creature currently is. A deliberate leaf
-- module (requires only ProfileTemplate types): both AssignmentService and
-- ExpeditionService need these cross-cutting checks, and putting them here keeps the
-- two services out of each other's require graphs.

local ProfileTemplate = require(script.Parent.Parent.PlayerData.ProfileTemplate)

type Profile = ProfileTemplate.Profile

local CreatureLocks = {}

-- Removes the creature from whichever station (if any) it is assigned to.
function CreatureLocks.RemoveFromAllStations(profile: Profile, uid: string)
	for _, station in profile.Stations do
		local index = table.find(station.AssignedCreatures, uid)
		if index then
			table.remove(station.AssignedCreatures, index)
			return
		end
	end
end

function CreatureLocks.IsOnExpedition(profile: Profile, uid: string): boolean
	for _, run in profile.Expeditions.Active do
		if table.find(run.CreatureUids, uid) then
			return true
		end
	end
	return false
end

return CreatureLocks
