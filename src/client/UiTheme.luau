--!strict
-- UiTheme.luau (v0.2)
-- Sicak amber/altin/tas/parsomen fantastik UI tema paleti ve animasyon yardimcilari.

local TweenService = game:GetService("TweenService")

local UiTheme = {}

UiTheme.Colors = {
	Background = Color3.fromRGB(28, 22, 18),
	Panel = Color3.fromRGB(40, 32, 26),
	PanelSoft = Color3.fromRGB(54, 44, 36),
	Gold = Color3.fromRGB(238, 186, 86),
	Amber = Color3.fromRGB(218, 134, 48),
	Parchment = Color3.fromRGB(248, 236, 212),
	Muted = Color3.fromRGB(196, 182, 162),
	Crimson = Color3.fromRGB(186, 68, 56),
	Emerald = Color3.fromRGB(68, 152, 92),
	Steel = Color3.fromRGB(78, 108, 138),
	Purple = Color3.fromRGB(108, 82, 148),
	HpRed = Color3.fromRGB(232, 78, 66),
	HpBack = Color3.fromRGB(56, 32, 28),
}

function UiTheme.ApplyCorner(parent: Instance, radius: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

function UiTheme.ApplyStroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or UiTheme.Colors.Gold
	s.Thickness = thickness or 1.5
	s.Transparency = transparency or 0.25
	s.Parent = parent
	return s
end

function UiTheme.ApplyGradient(parent: Instance, topColor: Color3, bottomColor: Color3, rotation: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(topColor, bottomColor)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

function UiTheme.AttachBounce(button: GuiButton)
	local baseSize = button.Size
	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 0.04,
		}):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 0,
			Size = baseSize,
		}):Play()
	end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.08, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.new(baseSize.X.Scale * 0.96, math.floor(baseSize.X.Offset * 0.96), baseSize.Y.Scale * 0.96, math.floor(baseSize.Y.Offset * 0.96)),
		}):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = baseSize,
		}):Play()
	end)
end

function UiTheme.MakeButton(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3, fontSize: number?): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.TextColor3 = UiTheme.Colors.Parchment
	b.TextSize = fontSize or 13
	b.TextWrapped = true
	b.AutoButtonColor = true
	b.Parent = parent
	UiTheme.ApplyCorner(b, 10)
	UiTheme.ApplyStroke(b, Color3.fromRGB(255, 224, 152), 1.0, 0.55)
	UiTheme.AttachBounce(b)
	return b
end

return UiTheme
