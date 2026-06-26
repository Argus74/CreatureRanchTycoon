--!strict
-- Full-screen hatch reveal: egg pops in, "cracks" partway through, then reveals the
-- granted creature's name tinted by rarity. Tap anywhere or wait to dismiss.

local TweenService = game:GetService("TweenService")
local RarityColors = require(script.Parent.RarityColors)
local SoundPlayer = require(script.Parent.Parent.SoundPlayer)

local DISPLAY_SECONDS = 3
local CARD_SIZE = UDim2.new(0, 260, 0, 200)

local HatchReveal = {}

function HatchReveal.show(screenGui: ScreenGui, creatureName: string, rarity: string)
	SoundPlayer.play("Hatch")
	local rarityColor = RarityColors.get(rarity)

	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 1
	overlay.ZIndex = 100
	overlay.Parent = screenGui

	local card = Instance.new("Frame")
	card.Size = UDim2.new(0, 0, 0, 0)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.BackgroundColor3 = rarityColor
	card.ZIndex = 101
	card.Parent = overlay

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = card

	local eggText = Instance.new("TextLabel")
	eggText.Size = UDim2.fromScale(1, 0.55)
	eggText.Position = UDim2.fromScale(0, 0.05)
	eggText.BackgroundTransparency = 1
	eggText.Text = "Egg"
	eggText.TextColor3 = Color3.new(1, 1, 1)
	eggText.Font = Enum.Font.GothamBold
	eggText.TextScaled = true
	eggText.ZIndex = 102
	eggText.Parent = card

	local rarityLabel = Instance.new("TextLabel")
	rarityLabel.Size = UDim2.new(1, 0, 0, 28)
	rarityLabel.Position = UDim2.fromScale(0, 0.62)
	rarityLabel.BackgroundTransparency = 1
	rarityLabel.Text = string.upper(rarity)
	rarityLabel.TextColor3 = Color3.new(1, 1, 1)
	rarityLabel.Font = Enum.Font.GothamBold
	rarityLabel.TextScaled = true
	rarityLabel.ZIndex = 102
	rarityLabel.Parent = card

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -16, 0, 32)
	nameLabel.Position = UDim2.new(0, 8, 0.8, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = creatureName
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.Font = Enum.Font.Gotham
	nameLabel.TextScaled = true
	nameLabel.ZIndex = 102
	nameLabel.Parent = card

	local hintLabel = Instance.new("TextLabel")
	hintLabel.Size = UDim2.new(1, 0, 0, 24)
	hintLabel.AnchorPoint = Vector2.new(0.5, 1)
	hintLabel.Position = UDim2.new(0.5, 0, 1, -12)
	hintLabel.BackgroundTransparency = 1
	hintLabel.Text = "Tap to dismiss"
	hintLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
	hintLabel.Font = Enum.Font.Gotham
	hintLabel.TextScaled = true
	hintLabel.TextTransparency = 0.2
	hintLabel.ZIndex = 102
	hintLabel.Parent = overlay

	TweenService:Create(overlay, TweenInfo.new(0.2), { BackgroundTransparency = 0.45 }):Play()
	TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = CARD_SIZE,
	}):Play()

	task.delay(0.8, function()
		if not card.Parent then
			return
		end
		TweenService:Create(card, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, CARD_SIZE.X.Offset + 20, 0, CARD_SIZE.Y.Offset + 16),
		}):Play()
		task.delay(0.1, function()
			if not card.Parent then
				return
			end
			eggText.Text = "Hatched!"
			TweenService:Create(card, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = CARD_SIZE,
			}):Play()
		end)
	end)

	local dismissed = false
	local function dismiss()
		if dismissed then
			return
		end
		dismissed = true
		TweenService:Create(overlay, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
		local shrink = TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.new(0, 0, 0, 0),
		})
		shrink:Play()
		shrink.Completed:Connect(function()
			overlay:Destroy()
		end)
	end

	local tapCatcher = Instance.new("TextButton")
	tapCatcher.Size = UDim2.fromScale(1, 1)
	tapCatcher.BackgroundTransparency = 1
	tapCatcher.Text = ""
	tapCatcher.ZIndex = 103
	tapCatcher.Parent = overlay
	tapCatcher.Activated:Connect(dismiss)

	task.delay(DISPLAY_SECONDS, dismiss)
end

return HatchReveal
