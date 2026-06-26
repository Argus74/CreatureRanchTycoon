--!strict
-- Ranch tab: one card per station. Each card shows a tier-progress bar (the
-- "ranch visibly grows" requirement), output/slot stats, assigned creature chips,
-- and an upgrade button sized for a thumb tap.

local STATION_ORDER = { "Pasture", "Refinery", "Market", "Hatchery", "Silo" }
local STATION_COLORS: { [string]: Color3 } = {
	Pasture = Color3.fromRGB(34, 197, 94),
	Refinery = Color3.fromRGB(168, 85, 247),
	Market = Color3.fromRGB(245, 158, 11),
	Hatchery = Color3.fromRGB(59, 130, 246),
	Silo = Color3.fromRGB(180, 120, 70),
}
local MAX_TIER = 8
local CARD_HEIGHT = 150

local Remotes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Net"):WaitForChild("Remotes"))
local SoundPlayer = require(script.Parent.Parent.SoundPlayer)

local RanchPanel = {}

function RanchPanel.new(parent: Instance)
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
	listLayout.Padding = UDim.new(0, 8)
	listLayout.Parent = list

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = list

	local cardCache: { [string]: { [string]: any } } = {}

	local function buildCard(stationName: string, layoutOrder: number)
		local color = STATION_COLORS[stationName] or Color3.fromRGB(120, 120, 120)

		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, CARD_HEIGHT)
		card.LayoutOrder = layoutOrder
		card.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
		card.Parent = list
		local cardCorner = Instance.new("UICorner")
		cardCorner.CornerRadius = UDim.new(0, 10)
		cardCorner.Parent = card

		local accent = Instance.new("Frame")
		accent.Size = UDim2.new(0, 6, 1, 0)
		accent.BackgroundColor3 = color
		accent.BorderSizePixel = 0
		accent.Parent = card

		local titleLabel = Instance.new("TextLabel")
		titleLabel.Size = UDim2.new(1, -160, 0, 30)
		titleLabel.Position = UDim2.new(0, 16, 0, 6)
		titleLabel.BackgroundTransparency = 1
		titleLabel.TextXAlignment = Enum.TextXAlignment.Left
		titleLabel.Font = Enum.Font.GothamBold
		titleLabel.TextScaled = true
		titleLabel.TextColor3 = Color3.new(1, 1, 1)
		titleLabel.Parent = card

		local statsLabel = Instance.new("TextLabel")
		statsLabel.Size = UDim2.new(1, -32, 0, 22)
		statsLabel.Position = UDim2.new(0, 16, 0, 38)
		statsLabel.BackgroundTransparency = 1
		statsLabel.TextXAlignment = Enum.TextXAlignment.Left
		statsLabel.Font = Enum.Font.Gotham
		statsLabel.TextScaled = true
		statsLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
		statsLabel.Parent = card

		-- Tier progress bar: the visible "ranch grows" indicator.
		local barTrack = Instance.new("Frame")
		barTrack.Size = UDim2.new(1, -32, 0, 10)
		barTrack.Position = UDim2.new(0, 16, 0, 64)
		barTrack.BackgroundColor3 = Color3.fromRGB(55, 55, 60)
		barTrack.BorderSizePixel = 0
		barTrack.Parent = card
		local barTrackCorner = Instance.new("UICorner")
		barTrackCorner.CornerRadius = UDim.new(1, 0)
		barTrackCorner.Parent = barTrack

		local barFill = Instance.new("Frame")
		barFill.Size = UDim2.new(0, 0, 1, 0)
		barFill.BackgroundColor3 = color
		barFill.BorderSizePixel = 0
		barFill.Parent = barTrack
		local barFillCorner = Instance.new("UICorner")
		barFillCorner.CornerRadius = UDim.new(1, 0)
		barFillCorner.Parent = barFill

		local chipsHolder = Instance.new("Frame")
		chipsHolder.Size = UDim2.new(1, -140, 0, 36)
		chipsHolder.Position = UDim2.new(0, 16, 0, 84)
		chipsHolder.BackgroundTransparency = 1
		chipsHolder.ClipsDescendants = true
		chipsHolder.Parent = card
		local chipsLayout = Instance.new("UIListLayout")
		chipsLayout.FillDirection = Enum.FillDirection.Horizontal
		chipsLayout.Padding = UDim.new(0, 4)
		chipsLayout.Parent = chipsHolder

		local upgradeButton = Instance.new("TextButton")
		upgradeButton.Size = UDim2.new(0, 120, 0, 44)
		upgradeButton.AnchorPoint = Vector2.new(1, 0)
		upgradeButton.Position = UDim2.new(1, -16, 0, 6)
		upgradeButton.Font = Enum.Font.GothamBold
		upgradeButton.TextScaled = true
		upgradeButton.TextColor3 = Color3.new(1, 1, 1)
		upgradeButton.BackgroundColor3 = color
		upgradeButton.AutoButtonColor = true
		upgradeButton.Parent = card
		local upgradeCorner = Instance.new("UICorner")
		upgradeCorner.CornerRadius = UDim.new(0, 8)
		upgradeCorner.Parent = upgradeButton
		upgradeButton.Activated:Connect(function()
			local ok = Remotes.GetRemoteFunction("UpgradeStation"):InvokeServer(stationName)
			if ok then
				SoundPlayer.play("Upgrade")
			end
		end)

		cardCache[stationName] = {
			titleLabel = titleLabel,
			statsLabel = statsLabel,
			barFill = barFill,
			chipsHolder = chipsHolder,
			upgradeButton = upgradeButton,
		}
	end

	for i, stationName in STATION_ORDER do
		buildCard(stationName, i)
	end

	local function update(state: any)
		local creatureNamesByUid: { [string]: string } = {}
		for uid, creature in state.Creatures do
			creatureNamesByUid[uid] = creature.Name or "?"
		end

		for _, stationName in STATION_ORDER do
			local station = state.Stations[stationName]
			local refs = cardCache[stationName]
			if station and refs then
				refs.titleLabel.Text = string.format("%s -- Tier %d/%d", stationName, station.Tier, MAX_TIER)
				refs.statsLabel.Text = string.format(
					"x%.2f output -- %d/%d slots",
					station.OutputMult,
					#station.AssignedCreatures,
					station.Slots
				)
				refs.barFill.Size = UDim2.new(station.Tier / MAX_TIER, 0, 1, 0)

				if station.NextUpgradeCost then
					refs.upgradeButton.Text = string.format("Upgrade\n%d Essence", station.NextUpgradeCost)
					refs.upgradeButton.AutoButtonColor = true
					refs.upgradeButton.BackgroundTransparency = 0
				else
					refs.upgradeButton.Text = "MAX TIER"
					refs.upgradeButton.AutoButtonColor = false
					refs.upgradeButton.BackgroundTransparency = 0.5
				end

				for _, child in refs.chipsHolder:GetChildren() do
					if child:IsA("TextLabel") then
						child:Destroy()
					end
				end
				for order, uid in station.AssignedCreatures do
					local chip = Instance.new("TextLabel")
					chip.Size = UDim2.new(0, 90, 1, 0)
					chip.LayoutOrder = order
					chip.BackgroundColor3 = Color3.fromRGB(50, 50, 56)
					chip.Text = creatureNamesByUid[uid] or "?"
					chip.TextColor3 = Color3.new(1, 1, 1)
					chip.Font = Enum.Font.Gotham
					chip.TextScaled = true
					chip.Parent = refs.chipsHolder
					local chipCorner = Instance.new("UICorner")
					chipCorner.CornerRadius = UDim.new(0, 6)
					chipCorner.Parent = chip
				end
			end
		end
	end

	return {
		Frame = root,
		Update = update,
	}
end

return RanchPanel
