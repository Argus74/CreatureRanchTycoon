--!strict
-- The central exploration zone (Phase 5.1): a themed model at the map center, between all
-- player plots, displaying every creature that players on THIS server currently have out
-- on expeditions. Theme selection is data-driven (ExplorationZoneConfig.ActiveTheme names
-- a Model in ServerStorage.ExplorationZoneThemes), so shipping an event theme is an asset
-- drop + one config edit. Every missing asset degrades to a warn-and-continue.
--
-- Display lifecycle: per-player Folders under the zone clone are the registry (no state
-- table to leak); any change rebuilds that player's clones and relays out ALL clones in
-- one evenly-spaced circle around the marker -- max 6 players x 9 creatures, trivially cheap.

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local ZoneConfig = require(Config:WaitForChild("ExplorationZoneConfig"))

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ProfileTemplate = require(script.Parent.Parent.PlayerData.ProfileTemplate)
local CreatureModelResolver = require(script.Parent.Parent.Creatures.CreatureModelResolver)

type Profile = ProfileTemplate.Profile

local zoneModel: Model? = nil
local marker: BasePart? = nil

local ExpeditionZoneService = {}

local function getDisplaysRoot(): Folder?
	if zoneModel == nil then
		return nil
	end
	local root = zoneModel:FindFirstChild("ExpeditionDisplays")
	if root == nil then
		root = Instance.new("Folder")
		root.Name = "ExpeditionDisplays"
		root.Parent = zoneModel
	end
	return root :: Folder
end

local function addOwnerBillboard(clone: Model, ownerName: string)
	local head = clone.PrimaryPart or clone:FindFirstChildWhichIsA("BasePart")
	if head == nil then
		return
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "OwnerTag"
	billboard.Size = UDim2.new(0, 120, 0, 24)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, clone:GetExtentsSize().Y / 2 + 1.5, 0)
	billboard.MaxDistance = 120
	billboard.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Gotham
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(235, 235, 235)
	label.TextStrokeTransparency = 0.4
	label.Text = ownerName
	label.Parent = billboard
end

-- Evenly space every displayed creature (all players) in one circle around the marker,
-- each facing outward from the center.
local function relayoutAll()
	local root = getDisplaysRoot()
	if root == nil or marker == nil then
		return
	end

	local clones: { Model } = {}
	for _, playerFolder in root:GetChildren() do
		for _, child in playerFolder:GetChildren() do
			if child:IsA("Model") then
				table.insert(clones, child)
			end
		end
	end

	local count = #clones
	local center = marker.CFrame
	for index, clone in clones do
		local angle = (index - 1) / math.max(count, 1) * math.pi * 2
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * ZoneConfig.DisplayRadius
		local extents = clone:GetExtentsSize()
		local position = center.Position + offset + Vector3.new(0, marker.Size.Y / 2 + extents.Y / 2, 0)
		-- Face outward: look from the circle position away from the center.
		clone:PivotTo(CFrame.lookAt(position, position + offset))
	end
end

function ExpeditionZoneService.RefreshPlayer(player: Player, profile: Profile)
	local root = getDisplaysRoot()
	if root == nil or marker == nil then
		return
	end

	local playerFolder = root:FindFirstChild(player.Name)
	if playerFolder == nil then
		playerFolder = Instance.new("Folder")
		playerFolder.Name = player.Name
		playerFolder.Parent = root
	end
	playerFolder:ClearAllChildren()

	for _, run in profile.Expeditions.Active do
		for _, uid in run.CreatureUids do
			local record = profile.Creatures[uid]
			local clone = record and CreatureModelResolver.BuildDisplayClone(uid, record)
			if clone then
				addOwnerBillboard(clone, player.DisplayName)
				clone.Parent = playerFolder
			end
		end
	end

	relayoutAll()
end

local function removePlayer(player: Player)
	local root = if zoneModel then zoneModel:FindFirstChild("ExpeditionDisplays") else nil
	local playerFolder = root and root:FindFirstChild(player.Name)
	if playerFolder then
		playerFolder:Destroy()
		relayoutAll()
	end
end

local function onPlayerAdded(player: Player)
	-- Same wait-for-profile pattern as PlotService: don't leak the thread if the player
	-- is kicked mid-load.
	while PlayerDataService.GetProfile(player) == nil do
		if player.Parent ~= Players then
			return
		end
		task.wait()
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile then
		ExpeditionZoneService.RefreshPlayer(player, profile)
	end
end

function ExpeditionZoneService.Init()
	local anchor = Workspace:FindFirstChild("ExplorationZoneAnchor")
	if anchor == nil or not anchor:IsA("BasePart") then
		warn("ExpeditionZoneService: Workspace.ExplorationZoneAnchor missing; exploration zone disabled")
		return
	end

	local themes = ServerStorage:FindFirstChild("ExplorationZoneThemes")
	local theme = themes and themes:FindFirstChild(ZoneConfig.ActiveTheme)
	if theme == nil or not theme:IsA("Model") then
		warn(`ExpeditionZoneService: theme "{ZoneConfig.ActiveTheme}" not found in ServerStorage.ExplorationZoneThemes; exploration zone disabled`)
		return
	end

	local clone = theme:Clone()
	clone.Name = "ExplorationZone"
	clone:PivotTo(anchor.CFrame)
	clone.Parent = Workspace
	zoneModel = clone

	local foundMarker = clone:FindFirstChild(ZoneConfig.DisplayMarkerName, true)
	if foundMarker and foundMarker:IsA("BasePart") then
		marker = foundMarker
	else
		warn(`ExpeditionZoneService: theme has no "{ZoneConfig.DisplayMarkerName}" part; zone shows but creature display is disabled`)
	end

	Players.PlayerAdded:Connect(function(player)
		task.spawn(onPlayerAdded, player)
	end)
	Players.PlayerRemoving:Connect(removePlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return ExpeditionZoneService
