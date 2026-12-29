--!strict
-- MenuController.luau
-- Sıcak fantastik ana menü: Irk seçici (İnsan/Ork ücretsiz, Elf/Cüce Mantar ile açılır),
-- Mantar sayacı ve InMenu niteliği (menüdeyken pasif Mantar sayacı duraklar).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Races = require(Shared:WaitForChild("Races"))

local MenuController = {}

local localPlayer = Players.LocalPlayer
local screenGui: ScreenGui? = nil
local mantarLabel: TextLabel? = nil
local statusLabel: TextLabel? = nil
local raceButtons: { [string]: TextButton } = {}
local unlockedRaces: { [string]: boolean } = { Insan = true, Ork = true }

local remotes: Folder
local setInMenuRemote: RemoteEvent
local selectRaceFunc: RemoteFunction
local unlockRaceFunc: RemoteFunction
local getSnapshotFunc: RemoteFunction
local onPlayCallback: (() -> ())? = nil

local function makeCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function refreshMantar()
	if mantarLabel then
		local m = localPlayer:GetAttribute("Mantar") or 0
		mantarLabel.Text = ("🍄 Mantar: %s"):format(tostring(m))
	end
end

local function refreshRaceCards()
	local selected = (localPlayer:GetAttribute("SelectedRace") :: string?) or "Insan"
	for raceId, btn in pairs(raceButtons) do
		local def = Races[raceId]
		if not def then
			continue
		end
		local isUnlocked = unlockedRaces[raceId] == true or def.DefaultUnlocked
		local isSelected = selected == raceId
		if isSelected then
			btn.BackgroundColor3 = Color3.fromRGB(168, 122, 54)
			btn.Text = ("%s\n[SEÇİLİ]\n%s"):format(def.DisplayName, def.SkillName)
		elseif isUnlocked then
			btn.BackgroundColor3 = Color3.fromRGB(64, 54, 44)
			btn.Text = ("%s\nSeç\n%s"):format(def.DisplayName, def.SkillName)
		else
			btn.BackgroundColor3 = Color3.fromRGB(48, 42, 38)
			btn.Text = ("%s\n🔒 %d Mantar\n%s"):format(def.DisplayName, def.UnlockCost, def.SkillName)
		end
	end
end

function MenuController.Open()
	if screenGui then
		screenGui.Enabled = true
	end
	setInMenuRemote:FireServer(true)
	refreshMantar()
	refreshRaceCards()
end

function MenuController.Close()
	if screenGui then
		screenGui.Enabled = false
	end
	setInMenuRemote:FireServer(false)
	if onPlayCallback then
		onPlayCallback()
	end
end

function MenuController.Init(onPlay: () -> ())
	onPlayCallback = onPlay
	remotes = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	setInMenuRemote = remotes:WaitForChild("SetInMenu") :: RemoteEvent
	selectRaceFunc = remotes:WaitForChild("SelectRace") :: RemoteFunction
	unlockRaceFunc = remotes:WaitForChild("UnlockRace") :: RemoteFunction
	getSnapshotFunc = remotes:WaitForChild("GetPlayerSnapshot") :: RemoteFunction

	local gui = Instance.new("ScreenGui")
	gui.Name = "EmberMenuGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	screenGui = gui

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(28, 22, 18)
	bg.BackgroundTransparency = 0.14
	bg.Parent = gui

	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(0.86, 0, 0.82, 0)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.BackgroundColor3 = Color3.fromRGB(42, 33, 26)
	panel.BorderSizePixel = 0
	panel.Parent = bg
	makeCorner(panel, 16)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(214, 162, 76)
	stroke.Thickness = 2
	stroke.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -32, 0, 52)
	title.Position = UDim2.fromOffset(16, 14)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.Text = GameConfig.GAME_TITLE
	title.TextColor3 = Color3.fromRGB(246, 206, 128)
	title.TextScaled = true
	title.Parent = panel

	mantarLabel = Instance.new("TextLabel")
	mantarLabel.Size = UDim2.new(0.5, 0, 0, 28)
	mantarLabel.Position = UDim2.fromOffset(20, 68)
	mantarLabel.BackgroundTransparency = 1
	mantarLabel.Font = Enum.Font.GothamSemibold
	mantarLabel.TextXAlignment = Enum.TextXAlignment.Left
	mantarLabel.Text = "🍄 Mantar: 0"
	mantarLabel.TextColor3 = Color3.fromRGB(252, 184, 92)
	mantarLabel.TextSize = 18
	mantarLabel.Parent = panel

	statusLabel = Instance.new("TextLabel")
	statusLabel.Size = UDim2.new(0.9, 0, 0, 24)
	statusLabel.Position = UDim2.new(0.05, 0, 0.72, 0)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Font = Enum.Font.Gotham
	statusLabel.Text = "Irkını seç ve oyuna başla. (Menüde Mantar sayacı duraklar)"
	statusLabel.TextColor3 = Color3.fromRGB(224, 212, 192)
	statusLabel.TextSize = 14
	statusLabel.Parent = panel

	local raceRow = Instance.new("Frame")
	raceRow.Size = UDim2.new(0.92, 0, 0.42, 0)
	raceRow.Position = UDim2.new(0.04, 0, 0.25, 0)
	raceRow.BackgroundTransparency = 1
	raceRow.Parent = panel

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0.02, 0)
	layout.Parent = raceRow

	for _, raceId in ipairs({ "Insan", "Ork", "Elf", "Cuce" }) do
		local def = Races[raceId]
		local btn = Instance.new("TextButton")
		btn.Name = "Race_" .. raceId
		btn.Size = UDim2.new(0.23, 0, 0.92, 0)
		btn.BackgroundColor3 = Color3.fromRGB(64, 54, 44)
		btn.Font = Enum.Font.GothamBold
		btn.TextColor3 = Color3.fromRGB(248, 238, 216)
		btn.TextSize = 15
		btn.TextWrapped = true
		btn.Parent = raceRow
		makeCorner(btn, 12)

		btn.Activated:Connect(function()
			local isUnlocked = unlockedRaces[raceId] == true or def.DefaultUnlocked
			if not isUnlocked then
				local res = unlockRaceFunc:InvokeServer(raceId)
				if res and res.Ok then
					unlockedRaces[raceId] = true
				end
				if statusLabel and res then
					statusLabel.Text = res.Message or ""
				end
			else
				local res = selectRaceFunc:InvokeServer(raceId)
				if statusLabel and res then
					statusLabel.Text = res.Message or ""
				end
			end
			refreshMantar()
			refreshRaceCards()
		end)

		raceButtons[raceId] = btn
	end

	local playBtn = Instance.new("TextButton")
	playBtn.Name = "PlayButton"
	playBtn.Size = UDim2.new(0.42, 0, 0, 52)
	playBtn.Position = UDim2.new(0.5, 0, 0.87, 0)
	playBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	playBtn.BackgroundColor3 = Color3.fromRGB(204, 134, 48)
	playBtn.Font = Enum.Font.GothamBold
	playBtn.Text = "OYNA"
	playBtn.TextColor3 = Color3.fromRGB(255, 248, 232)
	playBtn.TextSize = 22
	playBtn.Parent = panel
	makeCorner(playBtn, 12)

	playBtn.Activated:Connect(function()
		MenuController.Close()
	end)

	-- Sunucudan başlangıç verisini al
	task.spawn(function()
		local ok, snap = pcall(function()
			return getSnapshotFunc:InvokeServer()
		end)
		if ok and snap and snap.UnlockedRaces then
			unlockedRaces = snap.UnlockedRaces
		end
		refreshMantar()
		refreshRaceCards()
	end)

	localPlayer:GetAttributeChangedSignal("Mantar"):Connect(refreshMantar)
	localPlayer:GetAttributeChangedSignal("SelectedRace"):Connect(refreshRaceCards)

	MenuController.Open()
end

return MenuController
