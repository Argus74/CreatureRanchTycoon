--!strict
-- Phase 4 mobile-first HUD: a fixed currency bar, a tabbed content area (Ranch /
-- Creatures / Hatch / Bestiary), and a bottom tab bar sized for one-thumb use.
-- All sizing is scale-based or screen-relative so it reads correctly at any
-- aspect ratio. Replaces the throwaway Phase 3 single-column layout.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Net"):WaitForChild("Remotes"))

local RanchPanel = require(script.Parent.HudComponents.RanchPanel)
local CreaturesPanel = require(script.Parent.HudComponents.CreaturesPanel)
local HatchPanel = require(script.Parent.HudComponents.HatchPanel)
local ExplorePanel = require(script.Parent.HudComponents.ExplorePanel)
local BestiaryPanel = require(script.Parent.HudComponents.BestiaryPanel)
local NumberPop = require(script.Parent.HudComponents.NumberPop)
local SoundPlayer = require(script.Parent.SoundPlayer)

local POLL_SECONDS = 1
local CURRENCY_SOUND_COOLDOWN = 3 -- seconds between currency-gain audio ticks
local TOP_BAR_HEIGHT = 56
local TAB_BAR_HEIGHT = 64

local CURRENCY_ORDER = { "Berries", "Essence", "Coins" }
local CURRENCY_COLORS: { [string]: Color3 } = {
	Berries = Color3.fromRGB(220, 70, 70),
	Essence = Color3.fromRGB(80, 200, 220),
	Coins = Color3.fromRGB(245, 200, 60),
}

local TABS = { "Ranch", "Creatures", "Hatch", "Explore", "Bestiary" }

local Hud = {}

function Hud.Init()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "HudScreenGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	-- Currency bar
	local currencyBar = Instance.new("Frame")
	currencyBar.Name = "CurrencyBar"
	currencyBar.Size = UDim2.new(1, 0, 0, TOP_BAR_HEIGHT)
	currencyBar.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
	currencyBar.BorderSizePixel = 0
	currencyBar.Parent = screenGui

	local currencyLayout = Instance.new("UIListLayout")
	currencyLayout.FillDirection = Enum.FillDirection.Horizontal
	currencyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	currencyLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	currencyLayout.Padding = UDim.new(0, 4)
	currencyLayout.SortOrder = Enum.SortOrder.LayoutOrder
	currencyLayout.Parent = currencyBar

	local currencyCells: { [string]: { cell: Frame, label: TextLabel } } = {}
	for order, currencyName in CURRENCY_ORDER do
		local cell = Instance.new("Frame")
		cell.Size = UDim2.new(1 / #CURRENCY_ORDER, -8, 1, -8)
		cell.LayoutOrder = order
		cell.BackgroundTransparency = 1
		cell.Parent = currencyBar

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = CURRENCY_COLORS[currencyName]
		label.Text = string.format("%s: 0", currencyName)
		label.Parent = cell

		currencyCells[currencyName] = { cell = cell, label = label }
	end

	-- Content area, between the currency bar and the tab bar.
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.Size = UDim2.new(1, 0, 1, -(TOP_BAR_HEIGHT + TAB_BAR_HEIGHT))
	content.Position = UDim2.new(0, 0, 0, TOP_BAR_HEIGHT)
	content.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
	content.BorderSizePixel = 0
	content.Parent = screenGui

	-- Tab bar
	local tabBar = Instance.new("Frame")
	tabBar.Name = "TabBar"
	tabBar.Size = UDim2.new(1, 0, 0, TAB_BAR_HEIGHT)
	tabBar.AnchorPoint = Vector2.new(0, 1)
	tabBar.Position = UDim2.new(0, 0, 1, 0)
	tabBar.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
	tabBar.BorderSizePixel = 0
	tabBar.Parent = screenGui

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	-- Must be explicit: this layout was observed sorting by Name at runtime, which
	-- scrambles tab order now that the buttons have distinct names.
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabBar

	local panels = {
		Ranch = RanchPanel.new(content),
		Creatures = CreaturesPanel.new(content),
		Hatch = HatchPanel.new(content, screenGui),
		Explore = ExplorePanel.new(content),
		Bestiary = BestiaryPanel.new(content),
	}

	local tabButtons: { [string]: TextButton } = {}
	local activeTab = "Ranch"

	local function setActiveTab(tabName: string)
		activeTab = tabName
		content.Visible = true
		for name, panel in panels do
			panel.Frame.Visible = (name == tabName)
		end
		for name, button in tabButtons do
			button.BackgroundColor3 = (name == tabName) and Color3.fromRGB(50, 50, 60) or Color3.fromRGB(18, 18, 22)
		end
	end

	-- Tapping the active tab again closes the panel so the player can see their
	-- 3D ranch (Phase 4 visual progression); tapping any tab reopens it.
	local function hideContent()
		content.Visible = false
		for _, button in tabButtons do
			button.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
		end
	end

	for i, tabName in TABS do
		local button = Instance.new("TextButton")
		button.Name = tabName .. "Tab"
		-- Explicit LayoutOrder: with named buttons, equal LayoutOrders fall back to
		-- alphabetical Name order, which scrambles the intended tab sequence.
		button.LayoutOrder = i
		button.Size = UDim2.new(1 / #TABS, 0, 1, 0)
		button.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
		button.Font = Enum.Font.GothamBold
		button.TextScaled = true
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Text = tabName
		button.Parent = tabBar
		button.Activated:Connect(function()
			if activeTab == tabName and content.Visible then
				hideContent()
			else
				setActiveTab(tabName)
			end
		end)
		tabButtons[tabName] = button
	end

	setActiveTab(activeTab)

	local previousCurrencies: { [string]: number }? = nil
	local lastCurrencySound = 0

	local function rebuild(state: any)
		local anyCurrencyGained = false
		for _, currencyName in CURRENCY_ORDER do
			local value = state.Currencies[currencyName]
			local refs = currencyCells[currencyName]
			refs.label.Text = string.format("%s: %d", currencyName, math.floor(value))

			if previousCurrencies then
				local delta = value - previousCurrencies[currencyName]
				if delta > 0.5 then
					NumberPop.spawn(refs.cell, UDim2.new(0.5, 0, 1, 0), delta, CURRENCY_COLORS[currencyName])
					anyCurrencyGained = true
				end
			end
		end

		local now = os.clock()
		if anyCurrencyGained and (now - lastCurrencySound) >= CURRENCY_SOUND_COOLDOWN then
			SoundPlayer.play("CurrencyGain")
			lastCurrencySound = now
		end

		local nextPrevious = {}
		for _, currencyName in CURRENCY_ORDER do
			nextPrevious[currencyName] = state.Currencies[currencyName]
		end
		previousCurrencies = nextPrevious

		for _, panel in panels do
			panel.Update(state)
		end
	end

	task.spawn(function()
		while true do
			local ok, state = pcall(function()
				return Remotes.GetRemoteFunction("GetPlayerState"):InvokeServer()
			end)
			if ok and state then
				rebuild(state)
			end
			task.wait(POLL_SECONDS)
		end
	end)
end

return Hud
