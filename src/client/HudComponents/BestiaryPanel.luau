--!strict
-- Bestiary tab: collection-completion grid over the full CreatureConfig roster.
-- Owned species show name/rarity in full color; unowned species show as a
-- locked silhouette so players have a visible "what's left to find" goal.

local COLUMNS = 3
local CELL_HEIGHT = 96

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CreatureConfig = require(Shared:WaitForChild("Config"):WaitForChild("CreatureConfig"))
local RarityColors = require(script.Parent.RarityColors)

local BestiaryPanel = {}

function BestiaryPanel.new(parent: Instance)
	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = parent

	local grid = Instance.new("ScrollingFrame")
	grid.Size = UDim2.fromScale(1, 1)
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.ScrollBarThickness = 6
	grid.CanvasSize = UDim2.new(0, 0, 0, 0)
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.Parent = root

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.new(1 / COLUMNS, -6, 0, CELL_HEIGHT)
	gridLayout.CellPadding = UDim2.new(0, 6, 0, 6)
	gridLayout.Parent = grid

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = grid

	local cellsBySpeciesId: { [number]: { [string]: any } } = {}

	for order, entry in CreatureConfig do
		local cell = Instance.new("Frame")
		cell.LayoutOrder = order
		cell.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
		cell.Parent = grid
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = cell

		local rarityBar = Instance.new("Frame")
		rarityBar.Size = UDim2.new(1, 0, 0, 4)
		rarityBar.BorderSizePixel = 0
		rarityBar.Parent = cell
		local rarityBarCorner = Instance.new("UICorner")
		rarityBarCorner.CornerRadius = UDim.new(1, 0)
		rarityBarCorner.Parent = rarityBar

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -8, 0, 26)
		nameLabel.Position = UDim2.new(0, 4, 0, 10)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextScaled = true
		nameLabel.Parent = cell

		local rarityLabel = Instance.new("TextLabel")
		rarityLabel.Size = UDim2.new(1, -8, 0, 20)
		rarityLabel.Position = UDim2.new(0, 4, 0, 38)
		rarityLabel.BackgroundTransparency = 1
		rarityLabel.Font = Enum.Font.Gotham
		rarityLabel.TextScaled = true
		rarityLabel.Parent = cell

		local affinityLabel = Instance.new("TextLabel")
		affinityLabel.Size = UDim2.new(1, -8, 0, 18)
		affinityLabel.Position = UDim2.new(0, 4, 0, 60)
		affinityLabel.BackgroundTransparency = 1
		affinityLabel.Font = Enum.Font.Gotham
		affinityLabel.TextScaled = true
		affinityLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
		affinityLabel.Parent = cell

		cellsBySpeciesId[entry.Id] = {
			cell = cell,
			rarityBar = rarityBar,
			nameLabel = nameLabel,
			rarityLabel = rarityLabel,
			affinityLabel = affinityLabel,
			entry = entry,
		}
	end

	local function setOwned(refs: { [string]: any }, owned: boolean)
		local entry = refs.entry
		if owned then
			local color = RarityColors.get(entry.Rarity)
			refs.cell.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
			refs.rarityBar.BackgroundColor3 = color
			refs.nameLabel.Text = entry.Name
			refs.nameLabel.TextColor3 = Color3.new(1, 1, 1)
			refs.rarityLabel.Text = entry.Rarity
			refs.rarityLabel.TextColor3 = color
			refs.affinityLabel.Text = entry.Affinity
			refs.affinityLabel.Visible = true
		else
			refs.cell.BackgroundColor3 = Color3.fromRGB(18, 18, 20)
			refs.rarityBar.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
			refs.nameLabel.Text = "???"
			refs.nameLabel.TextColor3 = Color3.fromRGB(90, 90, 90)
			refs.rarityLabel.Text = "Undiscovered"
			refs.rarityLabel.TextColor3 = Color3.fromRGB(70, 70, 70)
			refs.affinityLabel.Visible = false
		end
	end

	local function update(state: any)
		local ownedSpeciesIds: { [number]: boolean } = {}
		for _, creature in state.Creatures do
			ownedSpeciesIds[creature.SpeciesId] = true
		end

		for speciesId, refs in cellsBySpeciesId do
			setOwned(refs, ownedSpeciesIds[speciesId] == true)
		end
	end

	return {
		Frame = root,
		Update = update,
	}
end

return BestiaryPanel
