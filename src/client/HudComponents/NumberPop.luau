--!strict
-- Floating "+N" resource-gain feedback. Spawns a label anchored to a screen-space
-- point, rises and fades, then destroys itself. Pure VFX -- never touches state.

local TweenService = game:GetService("TweenService")

local NumberPop = {}

function NumberPop.spawn(parent: Instance, anchor: UDim2, delta: number, color: Color3)
	if delta == 0 then
		return
	end

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0, 100, 0, 28)
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = anchor
	label.BackgroundTransparency = 1
	label.Text = string.format("%s%d", delta >= 0 and "+" or "-", math.floor(math.abs(delta) + 0.5))
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.ZIndex = 200
	label.Parent = parent

	local endAnchor = UDim2.new(anchor.X.Scale, anchor.X.Offset, anchor.Y.Scale, anchor.Y.Offset - 48)
	local tween = TweenService:Create(label, TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = endAnchor,
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween:Play()

	local connection: RBXScriptConnection
	connection = tween.Completed:Connect(function()
		connection:Disconnect()
		label:Destroy()
	end)
end

return NumberPop
