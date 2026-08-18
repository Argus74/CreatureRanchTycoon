--!strict
-- Explore tab (Phase 5.1): one card per ExpeditionConfig entry. Idle cards offer a "Send"
-- flow -- a bottom sheet (CreaturesPanel's sheet/scrim pattern, including the ZIndex>=51
-- input lesson) with multi-select rows for picking 1-3 eligible creatures. Active cards
-- show a live countdown (server-computed RemainingSeconds; no client clock math) and a
-- Claim button once ready.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ExpeditionConfig = require(Config:WaitForChild("ExpeditionConfig"))
local TuningConfig = require(Config:WaitForChild("TuningConfig"))
local CreatureConfig = require(Config:WaitForChild("CreatureConfig"))

local function findCreatureEntry(speciesId: number): any
	for _, entry in CreatureConfig :: { any } do
		if entry.Id == speciesId then
			return entry
		end
	end
	return nil
end
local Remotes = require(Shared:WaitForChild("Net"):WaitForChild("Remotes"))
local SoundPlayer = require(script.Parent.Parent.SoundPlayer)

local CARD_HEIGHT = 130
local SHEET_HEIGHT = 320
local PICKER_ROW_HEIGHT = 48

-- Stable card order: shortest expedition first.
local EXPEDITION_ORDER: { string } = {}
for name in ExpeditionConfig :: { [string]: any } do
	table.insert(EXPEDITION_ORDER, name)
end
table.sort(EXPEDITION_ORDER, function(a, b)
	return (ExpeditionConfig :: any)[a].DurationSeconds < (ExpeditionConfig :: any)[b].DurationSeconds
end)

local function formatDuration(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	if seconds >= 3600 then
		return string.format("%dh %02dm", seconds // 3600, (seconds % 3600) // 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local ExplorePanel = {}

function ExplorePanel.new(parent: Instance)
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
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = list

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = list

	local latestState: any = nil

	----------------------------------------------------------------
	-- Creature picker bottom sheet (multi-select, 1..MaxCreatures)
	----------------------------------------------------------------
	local sheet = Instance.new("Frame")
	sheet.Name = "PickerSheet"
	sheet.Size = UDim2.new(1, 0, 0, SHEET_HEIGHT)
	sheet.AnchorPoint = Vector2.new(0, 1)
	sheet.Position = UDim2.new(0, 0, 1, 0)
	sheet.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	sheet.BackgroundTransparency = 0.05
	sheet.ZIndex = 50
	sheet.Visible = false
	sheet.Parent = root
	local sheetCorner = Instance.new("UICorner")
	sheetCorner.CornerRadius = UDim.new(0, 12)
	sheetCorner.Parent = sheet

	local sheetTitle = Instance.new("TextLabel")
	sheetTitle.Size = UDim2.new(1, -20, 0, 28)
	sheetTitle.Position = UDim2.new(0, 10, 0, 8)
	sheetTitle.BackgroundTransparency = 1
	sheetTitle.Text = ""
	sheetTitle.TextColor3 = Color3.new(1, 1, 1)
	sheetTitle.Font = Enum.Font.GothamBold
	sheetTitle.TextScaled = true
	sheetTitle.ZIndex = 51
	sheetTitle.Parent = sheet

	local sheetSubtitle = Instance.new("TextLabel")
	sheetSubtitle.Size = UDim2.new(1, -20, 0, 20)
	sheetSubtitle.Position = UDim2.new(0, 10, 0, 36)
	sheetSubtitle.BackgroundTransparency = 1
	sheetSubtitle.Text = ""
	sheetSubtitle.TextColor3 = Color3.fromRGB(190, 190, 190)
	sheetSubtitle.Font = Enum.Font.Gotham
	sheetSubtitle.TextScaled = true
	sheetSubtitle.ZIndex = 51
	sheetSubtitle.Parent = sheet

	local pickerList = Instance.new("ScrollingFrame")
	pickerList.Size = UDim2.new(1, -20, 1, -130)
	pickerList.Position = UDim2.new(0, 10, 0, 60)
	pickerList.BackgroundTransparency = 1
	pickerList.BorderSizePixel = 0
	pickerList.ScrollBarThickness = 6
	pickerList.CanvasSize = UDim2.new(0, 0, 0, 0)
	pickerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	pickerList.ZIndex = 51
	pickerList.Parent = sheet
	local pickerLayout = Instance.new("UIListLayout")
	pickerLayout.Padding = UDim.new(0, 4)
	pickerLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pickerLayout.Parent = pickerList

	local confirmButton = Instance.new("TextButton")
	confirmButton.Size = UDim2.new(0.55, -15, 0, 52)
	confirmButton.AnchorPoint = Vector2.new(0, 1)
	confirmButton.Position = UDim2.new(0, 10, 1, -10)
	confirmButton.Font = Enum.Font.GothamBold
	confirmButton.TextScaled = true
	confirmButton.TextColor3 = Color3.new(1, 1, 1)
	confirmButton.BackgroundColor3 = Color3.fromRGB(60, 140, 80)
	confirmButton.ZIndex = 51
	confirmButton.Parent = sheet
	local confirmCorner = Instance.new("UICorner")
	confirmCorner.CornerRadius = UDim.new(0, 10)
	confirmCorner.Parent = confirmButton

	local cancelButton = Instance.new("TextButton")
	cancelButton.Size = UDim2.new(0.45, -15, 0, 52)
	cancelButton.AnchorPoint = Vector2.new(1, 1)
	cancelButton.Position = UDim2.new(1, -10, 1, -10)
	cancelButton.Text = "Cancel"
	cancelButton.Font = Enum.Font.Gotham
	cancelButton.TextScaled = true
	cancelButton.TextColor3 = Color3.new(1, 1, 1)
	cancelButton.BackgroundColor3 = Color3.fromRGB(50, 50, 58)
	cancelButton.ZIndex = 51
	cancelButton.Parent = sheet
	local cancelCorner = Instance.new("UICorner")
	cancelCorner.CornerRadius = UDim.new(0, 10)
	cancelCorner.Parent = cancelButton

	local scrim = Instance.new("TextButton")
	scrim.Size = UDim2.fromScale(1, 1)
	scrim.BackgroundTransparency = 1
	scrim.Text = ""
	scrim.ZIndex = 40
	scrim.Visible = false
	scrim.Parent = root

	local pickerExpeditionId: string? = nil
	local selectedUids: { [string]: boolean } = {}

	local function closeSheet()
		pickerExpeditionId = nil
		selectedUids = {}
		sheet.Visible = false
		scrim.Visible = false
	end
	scrim.Activated:Connect(closeSheet)
	cancelButton.Activated:Connect(closeSheet)

	local function selectedCount(): number
		local n = 0
		for _ in selectedUids do
			n += 1
		end
		return n
	end

	-- Mirrors ExpeditionService.computeEffectiveDuration for display only; the server
	-- recomputes authoritatively (same trust model as the STATION_AFFINITY mirror).
	local function projectedDuration(entry: any): number
		if latestState == nil then
			return entry.DurationSeconds
		end
		local speedBonus = 0
		for uid in selectedUids do
			local creature = latestState.Creatures[uid]
			if creature and (creature.Affinity == "Explorer" or creature.Affinity == "Hybrid") then
				-- Client snapshot has no Power; look it up from config by SpeciesId.
				local entryConfig = findCreatureEntry(creature.SpeciesId)
				if entryConfig then
					speedBonus += entryConfig.Power * TuningConfig.BaseExploreSpeedBonus
				end
			end
		end
		return entry.DurationSeconds / (1 + speedBonus)
	end

	local function refreshSheetChrome()
		if pickerExpeditionId == nil then
			return
		end
		local entry = (ExpeditionConfig :: any)[pickerExpeditionId]
		local count = selectedCount()
		sheetSubtitle.Text = string.format(
			"%d/%d selected -- est. %s",
			count,
			entry.MaxCreatures,
			formatDuration(projectedDuration(entry))
		)
		local valid = count >= entry.MinCreatures and count <= entry.MaxCreatures
		confirmButton.Text = "Send"
		confirmButton.AutoButtonColor = valid
		confirmButton.BackgroundColor3 = valid and Color3.fromRGB(60, 140, 80) or Color3.fromRGB(45, 60, 50)
	end

	local function rebuildPickerRows()
		for _, child in pickerList:GetChildren() do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		if latestState == nil or pickerExpeditionId == nil then
			return
		end

		local entry = (ExpeditionConfig :: any)[pickerExpeditionId]

		local assignedStationByUid: { [string]: string } = {}
		for stationName, station in latestState.Stations do
			for _, uid in station.AssignedCreatures do
				assignedStationByUid[uid] = stationName
			end
		end

		local order = 0
		for uid, creature in latestState.Creatures do
			if creature.OnExpedition then
				continue -- already out; not eligible
			end
			order += 1

			local row = Instance.new("TextButton")
			row.Size = UDim2.new(1, -6, 0, PICKER_ROW_HEIGHT)
			row.LayoutOrder = order
			row.Text = ""
			row.AutoButtonColor = true
			row.ZIndex = 51
			row.Parent = pickerList
			local rowCorner = Instance.new("UICorner")
			rowCorner.CornerRadius = UDim.new(0, 8)
			rowCorner.Parent = row

			local nameLabel = Instance.new("TextLabel")
			nameLabel.Size = UDim2.new(1, -16, 0, 24)
			nameLabel.Position = UDim2.new(0, 12, 0, 2)
			nameLabel.BackgroundTransparency = 1
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.Text = string.format("%s  (%s)", creature.Name or "Unknown", creature.Rarity)
			nameLabel.TextColor3 = Color3.new(1, 1, 1)
			nameLabel.Font = Enum.Font.GothamBold
			nameLabel.TextScaled = true
			nameLabel.ZIndex = 52
			nameLabel.Parent = row

			local subLabel = Instance.new("TextLabel")
			subLabel.Size = UDim2.new(1, -16, 0, 18)
			subLabel.Position = UDim2.new(0, 12, 0, 26)
			subLabel.BackgroundTransparency = 1
			subLabel.TextXAlignment = Enum.TextXAlignment.Left
			local assigned = assignedStationByUid[uid]
			subLabel.Text = if assigned
				then string.format("%s -- on %s, will stop producing", creature.Affinity or "Hybrid", assigned)
				else (creature.Affinity or "Hybrid")
			subLabel.TextColor3 = if assigned then Color3.fromRGB(235, 180, 100) else Color3.fromRGB(190, 190, 190)
			subLabel.Font = Enum.Font.Gotham
			subLabel.TextScaled = true
			subLabel.ZIndex = 52
			subLabel.Parent = row

			local function restyle()
				row.BackgroundColor3 = if selectedUids[uid] then Color3.fromRGB(45, 90, 60) else Color3.fromRGB(40, 40, 46)
			end
			restyle()

			row.Activated:Connect(function()
				if selectedUids[uid] then
					selectedUids[uid] = nil
				elseif selectedCount() < entry.MaxCreatures then
					selectedUids[uid] = true
				end
				restyle()
				refreshSheetChrome()
			end)
		end
	end

	local function openSheet(expeditionId: string)
		pickerExpeditionId = expeditionId
		selectedUids = {}
		sheetTitle.Text = string.format("Send creatures -- %s", (ExpeditionConfig :: any)[expeditionId].DisplayName)
		rebuildPickerRows()
		refreshSheetChrome()
		scrim.Visible = true
		sheet.Visible = true
	end

	confirmButton.Activated:Connect(function()
		if pickerExpeditionId == nil then
			return
		end
		local entry = (ExpeditionConfig :: any)[pickerExpeditionId]
		local count = selectedCount()
		if count < entry.MinCreatures or count > entry.MaxCreatures then
			return
		end
		local uids = {}
		for uid in selectedUids do
			table.insert(uids, uid)
		end
		local result = Remotes.GetRemoteFunction("StartExpedition"):InvokeServer(pickerExpeditionId, uids)
		if result then
			SoundPlayer.play("Upgrade")
		end
		closeSheet()
	end)

	----------------------------------------------------------------
	-- Expedition cards
	----------------------------------------------------------------
	local cardCache: { [string]: { [string]: any } } = {}

	local function buildCard(expeditionId: string, layoutOrder: number)
		local entry = (ExpeditionConfig :: any)[expeditionId]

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
		accent.BackgroundColor3 = Color3.fromRGB(90, 200, 140)
		accent.BorderSizePixel = 0
		accent.Parent = card

		local titleLabel = Instance.new("TextLabel")
		titleLabel.Size = UDim2.new(1, -160, 0, 28)
		titleLabel.Position = UDim2.new(0, 16, 0, 6)
		titleLabel.BackgroundTransparency = 1
		titleLabel.TextXAlignment = Enum.TextXAlignment.Left
		titleLabel.Font = Enum.Font.GothamBold
		titleLabel.TextScaled = true
		titleLabel.TextColor3 = Color3.new(1, 1, 1)
		titleLabel.Text = string.format("%s -- %s", entry.DisplayName, formatDuration(entry.DurationSeconds))
		titleLabel.Parent = card

		local rewardLabel = Instance.new("TextLabel")
		rewardLabel.Size = UDim2.new(1, -160, 0, 20)
		rewardLabel.Position = UDim2.new(0, 16, 0, 36)
		rewardLabel.BackgroundTransparency = 1
		rewardLabel.TextXAlignment = Enum.TextXAlignment.Left
		rewardLabel.Font = Enum.Font.Gotham
		rewardLabel.TextScaled = true
		rewardLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
		rewardLabel.Text = string.format(
			"%d Essence, %d Coins -- %d%% creature find",
			entry.Rewards.Essence,
			entry.Rewards.Coins,
			math.floor(entry.CreatureChance * 100 + 0.5)
		)
		rewardLabel.Parent = card

		local statusLabel = Instance.new("TextLabel")
		statusLabel.Size = UDim2.new(1, -160, 0, 22)
		statusLabel.Position = UDim2.new(0, 16, 0, 60)
		statusLabel.BackgroundTransparency = 1
		statusLabel.TextXAlignment = Enum.TextXAlignment.Left
		statusLabel.Font = Enum.Font.Gotham
		statusLabel.TextScaled = true
		statusLabel.TextColor3 = Color3.fromRGB(150, 200, 255)
		statusLabel.Text = ""
		statusLabel.Parent = card

		local resultLabel = Instance.new("TextLabel")
		resultLabel.Size = UDim2.new(1, -160, 0, 20)
		resultLabel.Position = UDim2.new(0, 16, 0, 86)
		resultLabel.BackgroundTransparency = 1
		resultLabel.TextXAlignment = Enum.TextXAlignment.Left
		resultLabel.Font = Enum.Font.Gotham
		resultLabel.TextScaled = true
		resultLabel.TextColor3 = Color3.fromRGB(120, 230, 150)
		resultLabel.Text = ""
		resultLabel.Parent = card

		local actionButton = Instance.new("TextButton")
		actionButton.Size = UDim2.new(0, 130, 0, 48)
		actionButton.AnchorPoint = Vector2.new(1, 0.5)
		actionButton.Position = UDim2.new(1, -14, 0.5, 0)
		actionButton.Font = Enum.Font.GothamBold
		actionButton.TextScaled = true
		actionButton.TextColor3 = Color3.new(1, 1, 1)
		actionButton.AutoButtonColor = true
		actionButton.Parent = card
		local actionCorner = Instance.new("UICorner")
		actionCorner.CornerRadius = UDim.new(0, 10)
		actionCorner.Parent = actionButton

		actionButton.Activated:Connect(function()
			local state = latestState
			local run = state and state.Expeditions and state.Expeditions[expeditionId]
			if run == nil then
				openSheet(expeditionId)
			elseif run.Ready then
				local result = Remotes.GetRemoteFunction("ClaimExpedition"):InvokeServer(expeditionId)
				if result then
					SoundPlayer.play("CurrencyGain")
					if result.Creature then
						local entryConfig = findCreatureEntry(result.Creature.SpeciesId)
						local creatureName = if entryConfig then entryConfig.Name else "a creature"
						resultLabel.Text = string.format("Found %s (%s)!", creatureName, result.Creature.Rarity)
					else
						resultLabel.Text = "Rewards collected!"
					end
					task.delay(6, function()
						if resultLabel.Text ~= "" then
							resultLabel.Text = ""
						end
					end)
				end
			end
		end)

		cardCache[expeditionId] = {
			statusLabel = statusLabel,
			actionButton = actionButton,
		}
	end

	for i, expeditionId in EXPEDITION_ORDER do
		buildCard(expeditionId, i)
	end

	local function update(state: any)
		latestState = state

		for _, expeditionId in EXPEDITION_ORDER do
			local refs = cardCache[expeditionId]
			local run = state.Expeditions and state.Expeditions[expeditionId]
			if run == nil then
				refs.statusLabel.Text = "Idle"
				refs.actionButton.Text = "Send"
				refs.actionButton.BackgroundColor3 = Color3.fromRGB(60, 140, 80)
			elseif run.Ready then
				refs.statusLabel.Text = string.format("%d creatures back!", #run.CreatureUids)
				refs.actionButton.Text = "Claim"
				refs.actionButton.BackgroundColor3 = Color3.fromRGB(245, 180, 50)
			else
				refs.statusLabel.Text = string.format(
					"%d creatures out -- %s left",
					#run.CreatureUids,
					formatDuration(run.RemainingSeconds)
				)
				refs.actionButton.Text = "..."
				refs.actionButton.BackgroundColor3 = Color3.fromRGB(55, 55, 62)
			end
		end

		-- Keep the picker fresh if it's open while state changes underneath it.
		if pickerExpeditionId then
			if state.Expeditions and state.Expeditions[pickerExpeditionId] then
				closeSheet() -- this type just started (e.g. race with another device)
			else
				rebuildPickerRows()
				refreshSheetChrome()
			end
		end
	end

	return {
		Frame = root,
		Update = update,
	}
end

return ExplorePanel
