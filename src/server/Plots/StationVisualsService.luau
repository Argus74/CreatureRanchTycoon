--!strict
-- Applies station-tier visual state to a cloned ranch plot (Phase 4: "the ranch visibly
-- grows"). Decorative parts inside each station model carry a MinTier attribute set at
-- build time in the RanchPlotTemplate; a tagged part is visible iff its station's tier
-- >= MinTier. Untagged parts are always visible. Data-driven: adding a new tier visual
-- is a Studio edit (part + attribute) with no code change, matching the config-entry
-- philosophy the GDD applies to creatures and stations.

local ProfileTemplate = require(script.Parent.Parent.PlayerData.ProfileTemplate)

type StationRecord = ProfileTemplate.StationRecord

local StationVisualsService = {}

-- Hidden parts keep their original Transparency/CanCollide stashed in attributes so
-- designed-translucent parts (glass domes, canopies) restore correctly when revealed.
local function setPartVisible(part: BasePart, visible: boolean)
	if part:GetAttribute("BaseTransparency") == nil then
		part:SetAttribute("BaseTransparency", part.Transparency)
		part:SetAttribute("BaseCanCollide", part.CanCollide)
	end
	part.Transparency = if visible then part:GetAttribute("BaseTransparency") :: number else 1
	part.CanCollide = if visible then part:GetAttribute("BaseCanCollide") :: boolean else false
	for _, child in part:GetChildren() do
		if child:IsA("Light") then
			child.Enabled = visible
		elseif child:IsA("ParticleEmitter") then
			child.Enabled = visible
		end
	end
end

function StationVisualsService.ApplyStation(plot: Model, stationName: string, tier: number)
	local station = plot:FindFirstChild(stationName)
	if station == nil then
		return
	end
	for _, descendant in station:GetDescendants() do
		if descendant:IsA("BasePart") then
			local minTier = descendant:GetAttribute("MinTier")
			if typeof(minTier) == "number" then
				setPartVisible(descendant, tier >= minTier)
			end
		end
	end
end

function StationVisualsService.ApplyAll(plot: Model, stations: { [string]: StationRecord })
	for stationName, record in stations do
		StationVisualsService.ApplyStation(plot, stationName, record.Tier)
	end
end

return StationVisualsService
