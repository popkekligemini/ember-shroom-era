--!strict
-- UiTheme.luau (v0.3)
-- Zenginlestirilmis sicak altin/bronz/obsidyen fantastik UI tema paleti, golge, PopIn ve mobil dokunmatik geri bildirimi.

local TweenService = game:GetService("TweenService")

local UiTheme = {}

UiTheme.Colors = {
	Background = Color3.fromRGB(22, 17, 14),
	Panel = Color3.fromRGB(36, 28, 22),
	PanelSoft = Color3.fromRGB(52, 41, 32),
	PanelGlow = Color3.fromRGB(72, 54, 38),
	Gold = Color3.fromRGB(246, 198, 92),
	Amber = Color3.fromRGB(224, 138, 46),
	Bronze = Color3.fromRGB(168, 114, 58),
	Parchment = Color3.fromRGB(252, 240, 216),
	Muted = Color3.fromRGB(204, 188, 166),
	Crimson = Color3.fromRGB(192, 68, 54),
	Emerald = Color3.fromRGB(64, 158, 94),
	Steel = Color3.fromRGB(78, 114, 148),
	Purple = Color3.fromRGB(112, 82, 158),
	HpRed = Color3.fromRGB(234, 78, 64),
	HpGreen = Color3.fromRGB(92, 214, 128),
	HpBack = Color3.fromRGB(48, 28, 24),
	Shadow = Color3.fromRGB(10, 7, 5),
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
	s.Thickness = thickness or 1.6
	s.Transparency = transparency or 0.2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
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

function UiTheme.ApplyShadow(parent: GuiObject, offset: number?, radius: number?): Frame
	local off = offset or 6
	local shadow = Instance.new("Frame")
	shadow.Name = "DropShadow"
	shadow.AnchorPoint = parent.AnchorPoint
	shadow.Position = UDim2.new(parent.Position.X.Scale, parent.Position.X.Offset, parent.Position.Y.Scale, parent.Position.Y.Offset + off)
	shadow.Size = UDim2.new(parent.Size.X.Scale, parent.Size.X.Offset + 4, parent.Size.Y.Scale, parent.Size.Y.Offset + 4)
	shadow.BackgroundColor3 = UiTheme.Colors.Shadow
	shadow.BackgroundTransparency = 0.52
	shadow.BorderSizePixel = 0
	shadow.ZIndex = math.max(0, parent.ZIndex - 1)
	shadow.Parent = parent.Parent
	UiTheme.ApplyCorner(shadow, radius or 16)
	return shadow
end

function UiTheme.PopIn(frame: GuiObject, targetSize: UDim2, duration: number?)
	local dur = duration or 0.28
	frame.Size = UDim2.new(
		targetSize.X.Scale * 0.92,
		math.floor(targetSize.X.Offset * 0.92),
		targetSize.Y.Scale * 0.92,
		math.floor(targetSize.Y.Offset * 0.92)
	)
	TweenService:Create(frame, TweenInfo.new(dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = targetSize,
	}):Play()
end

function UiTheme.AttachBounce(button: GuiButton)
	local baseSize = button.Size
	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 0.05,
		}):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 0,
			Size = baseSize,
		}):Play()
	end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.07, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.new(
				baseSize.X.Scale * 0.94,
				math.floor(baseSize.X.Offset * 0.94),
				baseSize.Y.Scale * 0.94,
				math.floor(baseSize.Y.Offset * 0.94)
			),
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
	b.BorderSizePixel = 0
	b.Parent = parent
	UiTheme.ApplyCorner(b, 11)
	UiTheme.ApplyStroke(b, Color3.fromRGB(255, 226, 152), 1.15, 0.45)
	UiTheme.ApplyGradient(
		b,
		color:Lerp(Color3.fromRGB(255, 245, 220), 0.14),
		color:Lerp(Color3.fromRGB(0, 0, 0), 0.16),
		90
	)
	UiTheme.AttachBounce(b)
	return b
end

return UiTheme
