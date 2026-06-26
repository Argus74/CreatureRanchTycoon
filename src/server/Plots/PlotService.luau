--!strict
-- Gives each player a physical ranch: claims a free anchor under Workspace.Plots, clones
-- ServerStorage.RanchPlotTemplate onto it, stamps the owner's name on the gate sign, and
-- applies tier visuals from the loaded profile. The plot is destroyed and its anchor
-- freed on leave. The template and anchors live in the .rbxl (built via MCP, outside the
-- Rojo tree), so this service degrades to a warn if they're missing rather than erroring.

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local StationVisualsService = require(script.Parent.StationVisualsService)
local CreatureDisplayService = require(script.Parent.CreatureDisplayService)

local plotsByPlayer: { [Player]: Model } = {}
local anchorOwners: { [BasePart]: Player } = {}

local PlotService = {}

local function findFreeAnchor(): BasePart?
	local folder = Workspace:FindFirstChild("Plots")
	if folder == nil then
		return nil
	end
	for _, child in folder:GetChildren() do
		if child:IsA("BasePart") and anchorOwners[child] == nil then
			return child
		end
	end
	return nil
end

local function onPlayerAdded(player: Player)
	-- Wait for the profile without leaking a thread if the player is kicked mid-load
	-- (PlayerDataService.WaitForProfile would spin forever in that case).
	while PlayerDataService.GetProfile(player) == nil do
		if player.Parent ~= Players then
			return
		end
		task.wait()
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end

	local template = ServerStorage:FindFirstChild("RanchPlotTemplate")
	if template == nil or not template:IsA("Model") then
		warn("PlotService: ServerStorage.RanchPlotTemplate is missing; no plot for", player.Name)
		return
	end

	local anchor = findFreeAnchor()
	if anchor == nil then
		warn("PlotService: no free plot anchor for", player.Name)
		return
	end

	local plot = template:Clone()
	plot.Name = player.Name .. "_Ranch"
	plot:PivotTo(anchor.CFrame)

	local sign = plot:FindFirstChild("PlotSign", true)
	if sign then
		local nameLabel = sign:FindFirstChild("NameLabel")
		if nameLabel and nameLabel:IsA("TextLabel") then
			nameLabel.Text = player.DisplayName .. "'s Ranch"
		end
	end

	StationVisualsService.ApplyAll(plot, profile.Stations)
	-- Before parenting: the plot is already pivoted, so display CFrames are correct and
	-- the plot appears atomically with its creatures in place.
	CreatureDisplayService.RefreshAssignable(plot, profile)
	plot.Parent = Workspace

	anchorOwners[anchor] = player
	plotsByPlayer[player] = plot

	-- Drop the player at their own front gate (the template's gate/sign are on local +Z)
	-- so they see their ranch immediately instead of hunting for it from the shared spawn.
	task.spawn(function()
		local character = player.Character or player.CharacterAdded:Wait()
		if player.Parent == Players and plot.Parent ~= nil then
			character:PivotTo(anchor.CFrame * CFrame.new(0, 4, 55))
		end
	end)
end

local function onPlayerRemoving(player: Player)
	local plot = plotsByPlayer[player]
	if plot then
		plot:Destroy()
		plotsByPlayer[player] = nil
	end
	for anchor, owner in anchorOwners do
		if owner == player then
			anchorOwners[anchor] = nil
		end
	end
end

function PlotService.GetPlot(player: Player): Model?
	return plotsByPlayer[player]
end

function PlotService.Init()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(onPlayerAdded, player)
	end)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return PlotService
