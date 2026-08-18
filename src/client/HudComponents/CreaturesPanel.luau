--!strict
-- Creatures tab: scrollable list of owned creatures. One-thumb assignment flow --
-- tap a creature card, then tap a station in the bottom sheet that appears.

local ASSIGNABLE_STATIONS = { "Pasture", "Refinery", "Market" }
local ROW_HEIGHT = 72
local SHEET_HEIGHT = 220

-- Mirrors AssignmentService's STATION_AFFINITY so the sheet hides incompatible buttons
-- before the remote is ever called, rather than letting the server reject silently.
local STATION_AFFINITY: { [string]: string } = {
	Pasture = "Forager",
	Refinery = "Refiner",
	Market = "Merchant",
}

local RarityColors = require(script.Parent.RarityColors)
local Remotes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Net"):WaitForChild("Remotes"))

local CreaturesPanel = {}

function CreaturesPanel.new(parent: Instance)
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
	listLayout.Padding = UDim.new(0, 6)
	listLayout.Parent = list

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = list

	-- Bottom sheet: appears when a creature is tapped, offers station targets.
	local sheet = Instance.new("Frame")
	sheet.Size = UDim2.new(1, 0, 0, SHEET_HEIGHT)
	sheet.AnchorPoint = Vector2.new(0, 1)
	sheet.Position = UDim2.new(0, 0, 1, 0) -- flush with the bottom edge; Visible toggles it
	sheet.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	sheet.BackgroundTransparency = 0.05
	sheet.ZIndex = 50
	sheet.Visible = false
	sheet.Parent = root

	local sheetCorner = Instance.new("UICorner")
	sheetCorner.CornerRadius = UDim.new(0, 12)
	sheetCorner.Parent = sheet

	local sheetLayout = Instance.new("UIListLayout")
	sheetLayout.Padding = UDim.new(0, 6)
	sheetLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	sheetLayout.Parent = sheet

	local sheetPadding = Instance.new("UIPadding")
	sheetPadding.PaddingTop = UDim.new(0, 10)
	sheetPadding.PaddingLeft = UDim.new(0, 10)
	sheetPadding.PaddingRight = UDim.new(0, 10)
	sheetPadding.PaddingBottom = UDim.new(0, 10)
	sheetPadding.Parent = sheet

	local sheetTitle = Instance.new("TextLabel")
	sheetTitle.Size = UDim2.new(1, 0, 0, 28)
	sheetTitle.LayoutOrder = 0
	sheetTitle.BackgroundTransparency = 1
	sheetTitle.Text = ""
	sheetTitle.TextColor3 = Color3.new(1, 1, 1)
	sheetTitle.Font = Enum.Font.GothamBold
	sheetTitle.TextScaled = true
	sheetTitle.Parent = sheet

	local sheetOpen = false
	local sheetUid: string? = nil
	local scrim: TextButton = nil :: any
	local stationButtons: { [string]: TextButton } = {}

	local function closeSheet()
		sheetOpen = false
		sheetUid = nil
		sheet.Visible = false
		scrim.Visible = false
	end

	local function makeSheetButton(text: string, layoutOrder: number, onClick: () -> ())
		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1, 0, 0, 56)
		button.LayoutOrder = layoutOrder
		button.Text = text
		button.TextScaled = true
		button.Font = Enum.Font.Gotham
		button.TextColor3 = Color3.new(1, 1, 1)
		button.BackgroundColor3 = Color3.fromRGB(50, 50, 58)
		button.AutoButtonColor = true
		button.ZIndex = 51 -- must exceed scrim (ZIndex=40) so buttons win the input hit-test
		button.Parent = sheet
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = button
		button.Activated:Connect(onClick)
		return button
	end

	for i, stationName in ASSIGNABLE_STATIONS do
		stationButtons[stationName] = makeSheetButton(string.format("Assign to %s", stationName), i, function()
			if sheetUid then
				Remotes.GetRemoteFunction("AssignCreature"):InvokeServer(sheetUid, stationName)
			end
			closeSheet()
		end)
	end

	makeSheetButton("Unassign", #ASSIGNABLE_STATIONS + 1, function()
		if sheetUid then
			Remotes.GetRemoteFunction("UnassignCreature"):InvokeServer(sheetUid)
		end
		closeSheet()
	end)

	makeSheetButton("Cancel", #ASSIGNABLE_STATIONS + 2, function()
		closeSheet()
	end)

	-- Tapping anywhere outside the sheet (but inside root) closes it.
	scrim = Instance.new("TextButton")
	scrim.Size = UDim2.fromScale(1, 1)
	scrim.BackgroundTransparency = 1
	scrim.Text = ""
	scrim.ZIndex = 40
	scrim.Visible = false
	scrim.Parent = root
	scrim.Activated:Connect(closeSheet)

	local function openSheet(uid: string, displayName: string, affinity: string?)
		sheetUid = uid
		sheetOpen = true
		sheetTitle.Text = displayName
		for _, stationName in ASSIGNABLE_STATIONS do
			local required = STATION_AFFINITY[stationName]
			stationButtons[stationName].Visible = (affinity == nil or affinity == "Hybrid" or affinity == required)
		end
		scrim.Visible = true
		sheet.Visible = true
	end

	local function makeRow(layoutOrder: number, uid: string, displayName: string, rarity: string, affinity: string?, assignment: string?, onExpedition: boolean)
		local row = Instance.new("TextButton")
		row.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
		row.LayoutOrder = layoutOrder
		row.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
		row.AutoButtonColor = true
		row.Text = ""
		row.Parent = list

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = row

		local rarityBar = Instance.new("Frame")
		rarityBar.Size = UDim2.new(0, 6, 1, 0)
		rarityBar.BackgroundColor3 = RarityColors.get(rarity)
		rarityBar.BorderSizePixel = 0
		rarityBar.Parent = row

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -90, 0, 28)
		nameLabel.Position = UDim2.new(0, 16, 0, 6)
		nameLabel.BackgroundTransparency = 1
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.Text = string.format("%s  (%s)", displayName, rarity)
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextScaled = true
		nameLabel.Parent = row

		local subLabel = Instance.new("TextLabel")
		subLabel.Size = UDim2.new(1, -90, 0, 22)
		subLabel.Position = UDim2.new(0, 16, 0, 36)
		subLabel.BackgroundTransparency = 1
		subLabel.TextXAlignment = Enum.TextXAlignment.Left
		local status = if onExpedition
			then "on expedition"
			elseif assignment then "@ " .. assignment
			else "unassigned"
		subLabel.Text = string.format("%s -- %s", affinity or "Hybrid", status)
		subLabel.TextColor3 = if onExpedition then Color3.fromRGB(150, 200, 255) else Color3.fromRGB(200, 200, 200)
		subLabel.Font = Enum.Font.Gotham
		subLabel.TextScaled = true
		subLabel.Parent = row

		row.Activated:Connect(function()
			if onExpedition then
				return -- tied up until its expedition is claimed; no assignment sheet
			end
			openSheet(uid, displayName, affinity)
		end)

		return row
	end

	local function update(state: any)
		for _, child in list:GetChildren() do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end

		local assignedStationByUid: { [string]: string } = {}
		for stationName, station in state.Stations do
			for _, uid in station.AssignedCreatures do
				assignedStationByUid[uid] = stationName
			end
		end

		local order = 0
		for uid, creature in state.Creatures do
			order += 1
			makeRow(order, uid, creature.Name or "Unknown", creature.Rarity, creature.Affinity, assignedStationByUid[uid], creature.OnExpedition == true)
		end

		if sheetOpen and sheetUid and state.Creatures[sheetUid] == nil then
			closeSheet()
		end
	end

	return {
		Frame = root,
		Update = update,
	}
end

return CreaturesPanel
