--!strict
-- Hatchery tab: one big thumb-sized button per egg tier. On a successful hatch,
-- triggers the rarity-tinted HatchReveal animation instead of a flat text update.

local EGG_NAMES = { "BasicEgg", "RareEgg", "EpicEgg" }
local RARITY_ORDER = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
local BUTTON_HEIGHT = 110

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Net"):WaitForChild("Remotes"))
local EggConfig = require(Shared:WaitForChild("Config"):WaitForChild("EggConfig"))
local CreatureConfig = require(Shared:WaitForChild("Config"):WaitForChild("CreatureConfig"))
local RarityColors = require(script.Parent.RarityColors)
local HatchReveal = require(script.Parent.HatchReveal)

local function bestOddsSummary(eggName: string): string
	local odds = EggConfig[eggName].Odds
	local parts = {}
	for _, rarity in RARITY_ORDER do
		local chance = odds[rarity]
		if chance > 0 then
			table.insert(parts, string.format("%s %.1f%%", rarity, chance * 100))
		end
	end
	return table.concat(parts, "  -  ")
end

local function findCreatureName(speciesId: number): string
	for _, entry in CreatureConfig do
		if entry.Id == speciesId then
			return entry.Name
		end
	end
	return "Unknown"
end

local HatchPanel = {}

function HatchPanel.new(parent: Instance, screenGui: ScreenGui)
	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = parent

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.fromScale(1, 1)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = root

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 10)
	listLayout.Parent = list

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = list

	for order, eggName in EGG_NAMES do
		local egg = EggConfig[eggName]

		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1, 0, 0, BUTTON_HEIGHT)
		button.LayoutOrder = order
		button.Text = ""
		button.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
		button.AutoButtonColor = true
		button.Parent = list
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = button

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -24, 0, 32)
		nameLabel.Position = UDim2.new(0, 12, 0, 8)
		nameLabel.BackgroundTransparency = 1
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextScaled = true
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.Text = string.format("%s -- %d Essence", egg.DisplayName, egg.CostEssence)
		nameLabel.Parent = button

		local oddsLabel = Instance.new("TextLabel")
		oddsLabel.Size = UDim2.new(1, -24, 0, 24)
		oddsLabel.Position = UDim2.new(0, 12, 0, 42)
		oddsLabel.BackgroundTransparency = 1
		oddsLabel.TextXAlignment = Enum.TextXAlignment.Left
		oddsLabel.Font = Enum.Font.Gotham
		oddsLabel.TextScaled = true
		oddsLabel.TextColor3 = Color3.fromRGB(190, 190, 190)
		oddsLabel.Text = bestOddsSummary(eggName)
		oddsLabel.Parent = button

		local tapHint = Instance.new("TextLabel")
		tapHint.Size = UDim2.new(1, -24, 0, 24)
		tapHint.Position = UDim2.new(0, 12, 0, 72)
		tapHint.BackgroundTransparency = 1
		tapHint.TextXAlignment = Enum.TextXAlignment.Left
		tapHint.Font = Enum.Font.GothamBold
		tapHint.TextScaled = true
		tapHint.TextColor3 = RarityColors.get("Legendary")
		tapHint.Text = "Tap to hatch"
		tapHint.Parent = button

		button.Activated:Connect(function()
			local ok, result = pcall(function()
				return Remotes.GetRemoteFunction("HatchEgg"):InvokeServer(eggName)
			end)
			if ok and result then
				local name = findCreatureName(result.SpeciesId)
				HatchReveal.show(screenGui, name, result.Rarity)
			end
		end)
	end

	return {
		Frame = root,
		Update = function(_state: any) end,
	}
end

return HatchPanel
