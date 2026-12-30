--!strict
-- MenuController.luau (v0.3)
-- Canli donen menu kamerasi + parlak altin/bronz fantastik UI + PopIn animasyon + yas/boy rozeti + mobil uyumlu kartlar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Races = require(Shared:WaitForChild("Races"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local MenuController = {}

local localPlayer = Players.LocalPlayer
local screenGui: ScreenGui? = nil
local panelFrame: Frame? = nil
local mantarLabel: TextLabel? = nil
local ageBadgeLabel: TextLabel? = nil
local statusLabel: TextLabel? = nil
local raceCards: { [string]: { Frame: Frame, Button: TextButton, Badge: TextLabel } } = {}
local unlockedRaces: { [string]: boolean } = { Insan = true, Ork = true }

local setInMenuRemote: RemoteEvent? = nil
local selectRaceFunc: RemoteFunction? = nil
local unlockRaceFunc: RemoteFunction? = nil
local getSnapshotFunc: RemoteFunction? = nil
local onPlayCallback: (() -> ())? = nil

local orbitConn: RBXScriptConnection? = nil
local orbitAngle = 0

local function startMenuCamera()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	if orbitConn then
		orbitConn:Disconnect()
	end
	cam.CameraType = Enum.CameraType.Scriptable
	orbitConn = RunService.RenderStepped:Connect(function(dt)
		orbitAngle += dt * 0.14
		local center = Vector3.new(0, 14, -30)
		local pos = center + Vector3.new(math.cos(orbitAngle) * 145, 58, math.sin(orbitAngle) * 145)
		cam.CFrame = CFrame.lookAt(pos, center)
	end)
end

local function stopMenuCamera()
	if orbitConn then
		orbitConn:Disconnect()
		orbitConn = nil
	end
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
	end
end

local function refreshMantar()
	if mantarLabel then
		local m = localPlayer:GetAttribute("Mantar") or 0
		mantarLabel.Text = ("🍄 %s"):format(tostring(m))
	end
end

local function refreshAge()
	if ageBadgeLabel then
		local a = localPlayer:GetAttribute("Age") or GameConfig.GROWTH.StartingAge
		local st = (localPlayer:GetAttribute("AgeStage") :: string?) or "Çocuk"
		ageBadgeLabel.Text = ("⏳ %d Yaş • %s"):format(a, st)
	end
end

local function refreshRaceCards()
	local selected = (localPlayer:GetAttribute("SelectedRace") :: string?) or "Insan"
	for raceId, card in pairs(raceCards) do
		local def = Races[raceId]
		if not def then
			continue
		end
		local isUnlocked = unlockedRaces[raceId] == true or def.DefaultUnlocked
		local isSelected = selected == raceId
		local stroke = card.Frame:FindFirstChildOfClass("UIStroke")
		if isSelected then
			if stroke then
				stroke.Color = UiTheme.Colors.Gold
				stroke.Thickness = 3.0
				stroke.Transparency = 0
			end
			card.Button.BackgroundColor3 = UiTheme.Colors.Amber
			card.Button.Text = "SEÇİLİ"
			card.Badge.Text = "Aktif Irk"
			card.Badge.TextColor3 = UiTheme.Colors.Gold
		elseif isUnlocked then
			if stroke then
				stroke.Color = def.Colors.Primary
				stroke.Thickness = 1.6
				stroke.Transparency = 0.25
			end
			card.Button.BackgroundColor3 = UiTheme.Colors.Emerald
			card.Button.Text = "SEÇ"
			card.Badge.Text = "Açık"
			card.Badge.TextColor3 = Color3.fromRGB(132, 228, 156)
		else
			if stroke then
				stroke.Color = Color3.fromRGB(118, 102, 86)
				stroke.Thickness = 1.4
				stroke.Transparency = 0.45
			end
			card.Button.BackgroundColor3 = Color3.fromRGB(78, 62, 48)
			card.Button.Text = ("🔒 %d Mantar"):format(def.UnlockCost)
			card.Badge.Text = "Kilitli"
			card.Badge.TextColor3 = UiTheme.Colors.Muted
		end
	end
end

function MenuController.Open()
	if screenGui then
		screenGui.Enabled = true
	end
	if panelFrame then
		UiTheme.PopIn(panelFrame, UDim2.new(0.92, 0, 0.88, 0), 0.28)
	end
	if setInMenuRemote then
		setInMenuRemote:FireServer(true)
	end
	startMenuCamera()
	refreshMantar()
	refreshAge()
	refreshRaceCards()
end

function MenuController.Close()
	if screenGui then
		screenGui.Enabled = false
	end
	stopMenuCamera()
	if setInMenuRemote then
		setInMenuRemote:FireServer(false)
	end
	if onPlayCallback then
		onPlayCallback()
	end
end

local function addStatBar(parent: Instance, labelText: string, value: number, yOffset: number, barColor: Color3)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.42, 0, 0, 14)
	lbl.Position = UDim2.new(0.06, 0, 0, yOffset)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamSemibold
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = labelText
	lbl.TextColor3 = UiTheme.Colors.Muted
	lbl.TextSize = 11
	lbl.Parent = parent

	local back = Instance.new("Frame")
	back.Size = UDim2.new(0.46, 0, 0, 7)
	back.Position = UDim2.new(0.48, 0, 0, yOffset + 4)
	back.BackgroundColor3 = Color3.fromRGB(28, 22, 18)
	back.BorderSizePixel = 0
	back.Parent = parent
	UiTheme.ApplyCorner(back, 4)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(math.clamp(value / 5, 0.1, 1), 1)
	fill.BackgroundColor3 = barColor
	fill.BorderSizePixel = 0
	fill.Parent = back
	UiTheme.ApplyCorner(fill, 4)
end

function MenuController.Init(onPlay: () -> ())
	onPlayCallback = onPlay

	-- Menu arayuzu Remote'lari beklemeden hemen kurulur
	local gui = Instance.new("ScreenGui")
	gui.Name = "EmberMenuGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	screenGui = gui

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(18, 13, 10)
	bg.BackgroundTransparency = 0.34
	bg.Parent = gui

	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(0.92, 0, 0.88, 0)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.BackgroundColor3 = UiTheme.Colors.Panel
	panel.BackgroundTransparency = 0.06
	panel.BorderSizePixel = 0
	panel.ZIndex = 2
	panel.Parent = bg
	UiTheme.ApplyCorner(panel, 20)
	UiTheme.ApplyStroke(panel, UiTheme.Colors.Gold, 2.4, 0.12)
	UiTheme.ApplyGradient(panel, Color3.fromRGB(58, 44, 32), Color3.fromRGB(26, 20, 16), 90)
	UiTheme.ApplyShadow(panel, 8, 22)
	panelFrame = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.56, 0, 0, 44)
	title.Position = UDim2.fromOffset(22, 12)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBlack
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = GameConfig.GAME_TITLE
	title.TextColor3 = UiTheme.Colors.Gold
	title.TextScaled = true
	title.Parent = panel

	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.new(0.56, 0, 0, 20)
	subtitle.Position = UDim2.fromOffset(24, 54)
	subtitle.BackgroundTransparency = 1
	subtitle.Font = Enum.Font.GothamSemibold
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.Text = "v" .. GameConfig.VERSION .. " • Ölümsüz & Her 200sn Yaşlanma • 100 Oyuncu"
	subtitle.TextColor3 = UiTheme.Colors.Muted
	subtitle.TextSize = 12
	subtitle.Parent = panel

	-- Sag ust Yas & Mantar rozetleri
	local ageBadge = Instance.new("Frame")
	ageBadge.Size = UDim2.fromOffset(146, 36)
	ageBadge.Position = UDim2.new(1, -290, 0, 20)
	ageBadge.BackgroundColor3 = UiTheme.Colors.PanelSoft
	ageBadge.Parent = panel
	UiTheme.ApplyCorner(ageBadge, 12)
	UiTheme.ApplyStroke(ageBadge, UiTheme.Colors.Bronze, 1.4, 0.2)

	ageBadgeLabel = Instance.new("TextLabel")
	ageBadgeLabel.Size = UDim2.fromScale(1, 1)
	ageBadgeLabel.BackgroundTransparency = 1
	ageBadgeLabel.Font = Enum.Font.GothamBold
	ageBadgeLabel.Text = "⏳ 12 Yaş • Çocuk"
	ageBadgeLabel.TextColor3 = UiTheme.Colors.Parchment
	ageBadgeLabel.TextSize = 13
	ageBadgeLabel.Parent = ageBadge

	local mantarBadge = Instance.new("Frame")
	mantarBadge.Size = UDim2.fromOffset(122, 36)
	mantarBadge.Position = UDim2.new(1, -138, 0, 20)
	mantarBadge.BackgroundColor3 = UiTheme.Colors.PanelSoft
	mantarBadge.Parent = panel
	UiTheme.ApplyCorner(mantarBadge, 12)
	UiTheme.ApplyStroke(mantarBadge, UiTheme.Colors.Gold, 1.4, 0.2)

	mantarLabel = Instance.new("TextLabel")
	mantarLabel.Size = UDim2.fromScale(1, 1)
	mantarLabel.BackgroundTransparency = 1
	mantarLabel.Font = Enum.Font.GothamBold
	mantarLabel.Text = "🍄 0"
	mantarLabel.TextColor3 = UiTheme.Colors.Gold
	mantarLabel.TextSize = 15
	mantarLabel.Parent = mantarBadge

	statusLabel = Instance.new("TextLabel")
	statusLabel.Size = UDim2.new(0.92, 0, 0, 22)
	statusLabel.Position = UDim2.new(0.04, 0, 0.77, 0)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Font = Enum.Font.GothamSemibold
	statusLabel.Text = "Irkını seç ve adaya in! (Menüdeyken Mantar & Yaş sayacı duraklar)"
	statusLabel.TextColor3 = UiTheme.Colors.Parchment
	statusLabel.TextSize = 13
	statusLabel.Parent = panel

	local raceRow = Instance.new("Frame")
	raceRow.Size = UDim2.new(0.95, 0, 0.56, 0)
	raceRow.Position = UDim2.new(0.025, 0, 0.19, 0)
	raceRow.BackgroundTransparency = 1
	raceRow.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0.016, 0)
	layout.Parent = raceRow

	for _, raceId in ipairs({ "Insan", "Ork", "Elf", "Cuce" }) do
		local def = Races[raceId]
		local card = Instance.new("Frame")
		card.Name = "Card_" .. raceId
		card.Size = UDim2.new(0.236, 0, 0.98, 0)
		card.BackgroundColor3 = UiTheme.Colors.PanelSoft
		card.Parent = raceRow
		UiTheme.ApplyCorner(card, 14)
		UiTheme.ApplyStroke(card, def.Colors.Primary, 1.8, 0.2)
		UiTheme.ApplyGradient(card, Color3.fromRGB(62, 48, 38), Color3.fromRGB(36, 28, 22), 90)

		local header = Instance.new("Frame")
		header.Size = UDim2.new(1, 0, 0, 44)
		header.BackgroundColor3 = def.Colors.Primary
		header.BorderSizePixel = 0
		header.Parent = card
		UiTheme.ApplyCorner(header, 14)

		local rTitle = Instance.new("TextLabel")
		rTitle.Size = UDim2.new(1, -12, 0, 24)
		rTitle.Position = UDim2.fromOffset(8, 3)
		rTitle.BackgroundTransparency = 1
		rTitle.Font = Enum.Font.GothamBlack
		rTitle.TextXAlignment = Enum.TextXAlignment.Left
		rTitle.Text = def.DisplayName
		rTitle.TextColor3 = UiTheme.Colors.Parchment
		rTitle.TextSize = 18
		rTitle.Parent = header

		local badge = Instance.new("TextLabel")
		badge.Size = UDim2.new(1, -12, 0, 14)
		badge.Position = UDim2.fromOffset(8, 26)
		badge.BackgroundTransparency = 1
		badge.Font = Enum.Font.GothamBold
		badge.TextXAlignment = Enum.TextXAlignment.Left
		badge.Text = if def.DefaultUnlocked then "Açık" else "Kilitli"
		badge.TextColor3 = UiTheme.Colors.Gold
		badge.TextSize = 11
		badge.Parent = header

		local tag = Instance.new("TextLabel")
		tag.Size = UDim2.new(1, -16, 0, 28)
		tag.Position = UDim2.fromOffset(8, 48)
		tag.BackgroundTransparency = 1
		tag.Font = Enum.Font.Gotham
		tag.TextWrapped = true
		tag.TextXAlignment = Enum.TextXAlignment.Left
		tag.Text = def.Tagline
		tag.TextColor3 = UiTheme.Colors.Parchment
		tag.TextSize = 11
		tag.Parent = card

		addStatBar(card, "Can", def.StatBars.Health, 80, Color3.fromRGB(232, 86, 72))
		addStatBar(card, "Hız", def.StatBars.Speed, 98, Color3.fromRGB(92, 212, 168))
		addStatBar(card, "İnşaat", def.StatBars.Build, 116, Color3.fromRGB(242, 192, 78))
		addStatBar(card, "Hasar", def.StatBars.Damage, 134, Color3.fromRGB(242, 124, 58))
		addStatBar(card, "Zırh", def.StatBars.Armor, 152, Color3.fromRGB(132, 178, 224))

		local skillBox = Instance.new("TextLabel")
		skillBox.Size = UDim2.new(1, -16, 0, 44)
		skillBox.Position = UDim2.fromOffset(8, 172)
		skillBox.BackgroundTransparency = 1
		skillBox.Font = Enum.Font.GothamSemibold
		skillBox.TextWrapped = true
		skillBox.TextXAlignment = Enum.TextXAlignment.Left
		skillBox.TextYAlignment = Enum.TextYAlignment.Top
		skillBox.Text = ("★ %s: %s"):format(def.SkillName, def.SkillDescription)
		skillBox.TextColor3 = Color3.fromRGB(252, 218, 138)
		skillBox.TextSize = 11
		skillBox.Parent = card

		local btn = UiTheme.MakeButton(
			card,
			"SEÇ",
			UDim2.new(0.88, 0, 0, 38),
			UDim2.new(0.06, 0, 1, -46),
			UiTheme.Colors.Emerald,
			14
		)

		btn.Activated:Connect(function()
			local isUnlocked = unlockedRaces[raceId] == true or def.DefaultUnlocked
			if not isUnlocked and unlockRaceFunc then
				local res = unlockRaceFunc:InvokeServer(raceId)
				if res and res.Ok then
					unlockedRaces[raceId] = true
				end
				if statusLabel and res then
					statusLabel.Text = res.Message or ""
				end
			elseif selectRaceFunc then
				local res = selectRaceFunc:InvokeServer(raceId)
				if statusLabel and res then
					statusLabel.Text = res.Message or ""
				end
			end
			refreshMantar()
			refreshAge()
			refreshRaceCards()
		end)

		raceCards[raceId] = { Frame = card, Button = btn, Badge = badge }
	end

	local playBtn = UiTheme.MakeButton(
		panel,
		"⚔  OYNA  ⚔",
		UDim2.new(0.4, 0, 0, 52),
		UDim2.new(0.5, 0, 0.9, 0),
		UiTheme.Colors.Amber,
		22
	)
	playBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	playBtn.Activated:Connect(function()
		MenuController.Close()
	end)

	-- Remote baglantilarini arka planda guvenle al
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 15) :: Folder?
		if not remotes then
			return
		end
		setInMenuRemote = remotes:WaitForChild("SetInMenu", 10) :: RemoteEvent?
		selectRaceFunc = remotes:WaitForChild("SelectRace", 10) :: RemoteFunction?
		unlockRaceFunc = remotes:WaitForChild("UnlockRace", 10) :: RemoteFunction?
		getSnapshotFunc = remotes:WaitForChild("GetPlayerSnapshot", 10) :: RemoteFunction?

		if setInMenuRemote and screenGui and screenGui.Enabled then
			setInMenuRemote:FireServer(true)
		end
		if getSnapshotFunc then
			local ok, snap = pcall(function()
				return getSnapshotFunc:InvokeServer()
			end)
			if ok and snap and snap.UnlockedRaces then
				unlockedRaces = snap.UnlockedRaces
			end
		end
		refreshMantar()
		refreshAge()
		refreshRaceCards()
	end)

	localPlayer:GetAttributeChangedSignal("Mantar"):Connect(refreshMantar)
	localPlayer:GetAttributeChangedSignal("Age"):Connect(refreshAge)
	localPlayer:GetAttributeChangedSignal("AgeStage"):Connect(refreshAge)
	localPlayer:GetAttributeChangedSignal("SelectedRace"):Connect(refreshRaceCards)

	MenuController.Open()
end

return MenuController
