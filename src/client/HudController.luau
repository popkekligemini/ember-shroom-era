--!strict
-- HudController.luau (v0.3)
-- Modern mobil uyumlu fantastik HUD (GM 20 Pro dostu dokunmatik boyutlar):
-- * Ust orta Klan/Cag/Bayrak durum hapi
-- * Alt sol can cubugu + Mantar rozeti + Yas & Gelisim Evresi gostergesi
-- * Alt sag buyutulmus dokunmatik savas dugmeleri
-- * 3 sekmeli Uretim (Crafting) paneli (Hizli / Calisma Masasi / Ocak & Sunak)
-- * Maliyet gostergeli Blueprint secici

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Races = require(Shared:WaitForChild("Races"))
local CraftingRecipes = require(Shared:WaitForChild("CraftingRecipes"))
local Blueprints = require(Shared:WaitForChild("Blueprints"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local HudController = {}

local localPlayer = Players.LocalPlayer
local screenGui: ScreenGui? = nil
local hpFill: Frame? = nil
local hpText: TextLabel? = nil
local mantarLabel: TextLabel? = nil
local ageLabel: TextLabel? = nil
local clanPillText: TextLabel? = nil
local toastLabel: TextLabel? = nil
local drawerFrame: Frame? = nil
local drawerTitle: TextLabel? = nil
local drawerList: ScrollingFrame? = nil
local tabRow: Frame? = nil

local function formatCost(cost: { [string]: number }): string
	local parts = {}
	for k, v in pairs(cost) do
		local name = if GameConfig.RESOURCES[k] then GameConfig.RESOURCES[k].DisplayName else k
		table.insert(parts, ("%d %s"):format(v, name))
	end
	return table.concat(parts, " • ")
end

local function showToast(msg: string)
	if not toastLabel then
		return
	end
	toastLabel.Text = msg
	toastLabel.Visible = true
	local current = msg
	task.delay(3, function()
		if toastLabel and toastLabel.Text == current then
			toastLabel.Visible = false
		end
	end)
end

local function clearDrawer()
	if not drawerList then
		return
	end
	for _, ch in ipairs(drawerList:GetChildren()) do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
end

function HudController.SetVisible(visible: boolean)
	if screenGui then
		screenGui.Enabled = visible
	end
end

function HudController.Init(callbacks: {
	OnOpenMenu: () -> (),
	OnSelectBlueprint: (blueprintId: string?) -> (),
	OnPlayAnimation: ((actionName: string, extra: string?) -> ())?,
})
	local remotes = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	local notifyRemote = remotes:WaitForChild("Notify") :: RemoteEvent
	local combatAttackRemote = remotes:WaitForChild("CombatAttack") :: RemoteEvent
	local combatActionRemote = remotes:WaitForChild("CombatAction") :: RemoteEvent
	local equipWeaponRemote = remotes:WaitForChild("EquipWeapon") :: RemoteEvent
	local raceSkillRemote = remotes:WaitForChild("RaceSkill") :: RemoteEvent
	local clanActionFunc = remotes:WaitForChild("ClanAction") :: RemoteFunction
	local craftFunc = remotes:WaitForChild("CraftRecipe") :: RemoteFunction

	local gui = Instance.new("ScreenGui")
	gui.Name = "EmberHudGui"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	screenGui = gui

	-- Ust orta Klan / Cag durum hapi
	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromOffset(298, 36)
	pill.Position = UDim2.new(0.5, 0, 0, 10)
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.BackgroundColor3 = UiTheme.Colors.Panel
	pill.BackgroundTransparency = 0.1
	pill.Parent = gui
	UiTheme.ApplyCorner(pill, 18)
	UiTheme.ApplyStroke(pill, UiTheme.Colors.Gold, 1.5, 0.25)

	clanPillText = Instance.new("TextLabel")
	clanPillText.Size = UDim2.fromScale(1, 1)
	clanPillText.BackgroundTransparency = 1
	clanPillText.Font = Enum.Font.GothamBold
	clanPillText.TextColor3 = UiTheme.Colors.Parchment
	clanPillText.TextSize = 13
	clanPillText.Text = "Klan: Klansız • Taş Çağı"
	clanPillText.Parent = pill

	-- Bildirim etiketi
	toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.fromOffset(334, 32)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 52)
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.BackgroundColor3 = UiTheme.Colors.PanelSoft
	toastLabel.BackgroundTransparency = 0.06
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextColor3 = UiTheme.Colors.Gold
	toastLabel.TextSize = 13
	toastLabel.Visible = false
	toastLabel.Parent = gui
	UiTheme.ApplyCorner(toastLabel, 11)
	UiTheme.ApplyStroke(toastLabel, UiTheme.Colors.Amber, 1.3, 0.25)

	-- Alt sol HP, Mantar ve Yas/Evre karti
	local leftCard = Instance.new("Frame")
	leftCard.Size = UDim2.fromOffset(238, 92)
	leftCard.Position = UDim2.new(0, 12, 1, -104)
	leftCard.BackgroundColor3 = UiTheme.Colors.Panel
	leftCard.BackgroundTransparency = 0.1
	leftCard.Parent = gui
	UiTheme.ApplyCorner(leftCard, 14)
	UiTheme.ApplyStroke(leftCard, UiTheme.Colors.Gold, 1.4, 0.28)
	UiTheme.ApplyGradient(leftCard, Color3.fromRGB(54, 42, 32), Color3.fromRGB(30, 23, 18), 90)

	local hpBack = Instance.new("Frame")
	hpBack.Size = UDim2.new(1, -20, 0, 20)
	hpBack.Position = UDim2.fromOffset(10, 10)
	hpBack.BackgroundColor3 = UiTheme.Colors.HpBack
	hpBack.Parent = leftCard
	UiTheme.ApplyCorner(hpBack, 9)

	hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = UiTheme.Colors.HpGreen
	hpFill.Parent = hpBack
	UiTheme.ApplyCorner(hpFill, 9)

	hpText = Instance.new("TextLabel")
	hpText.Size = UDim2.fromScale(1, 1)
	hpText.BackgroundTransparency = 1
	hpText.Font = Enum.Font.GothamBold
	hpText.TextColor3 = UiTheme.Colors.Parchment
	hpText.TextSize = 12
	hpText.Text = "100 / 100"
	hpText.Parent = hpBack

	mantarLabel = Instance.new("TextLabel")
	mantarLabel.Size = UDim2.new(1, -20, 0, 22)
	mantarLabel.Position = UDim2.fromOffset(10, 36)
	mantarLabel.BackgroundTransparency = 1
	mantarLabel.Font = Enum.Font.GothamBold
	mantarLabel.TextXAlignment = Enum.TextXAlignment.Left
	mantarLabel.TextColor3 = UiTheme.Colors.Gold
	mantarLabel.TextSize = 13
	mantarLabel.Text = "🍄 Mantar: 0"
	mantarLabel.Parent = leftCard

	ageLabel = Instance.new("TextLabel")
	ageLabel.Size = UDim2.new(1, -20, 0, 22)
	ageLabel.Position = UDim2.fromOffset(10, 60)
	ageLabel.BackgroundTransparency = 1
	ageLabel.Font = Enum.Font.GothamSemibold
	ageLabel.TextXAlignment = Enum.TextXAlignment.Left
	ageLabel.TextColor3 = UiTheme.Colors.Parchment
	ageLabel.TextSize = 13
	ageLabel.Text = "⏳ 12 Yaş • Çocuk"
	ageLabel.Parent = leftCard

	-- Sag ust hizli dugmeler (mobil dokunmatik dostu 38px yukseklik)
	local menuBtn = UiTheme.MakeButton(gui, "Menü", UDim2.fromOffset(68, 38), UDim2.new(1, -78, 0, 10), Color3.fromRGB(102, 74, 48), 13)
	menuBtn.Activated:Connect(function()
		callbacks.OnSelectBlueprint(nil)
		callbacks.OnOpenMenu()
	end)

	local craftBtn = UiTheme.MakeButton(gui, "Üretim", UDim2.fromOffset(74, 38), UDim2.new(1, -158, 0, 10), UiTheme.Colors.Emerald, 13)
	local buildBtn = UiTheme.MakeButton(gui, "İnşa", UDim2.fromOffset(66, 38), UDim2.new(1, -230, 0, 10), UiTheme.Colors.Purple, 13)
	local clanBtn = UiTheme.MakeButton(gui, "Klan", UDim2.fromOffset(66, 38), UDim2.new(1, -302, 0, 10), UiTheme.Colors.Amber, 13)

	-- Sag cekmece
	drawerFrame = Instance.new("Frame")
	drawerFrame.Size = UDim2.fromOffset(286, 298)
	drawerFrame.Position = UDim2.new(1, -296, 0, 56)
	drawerFrame.BackgroundColor3 = UiTheme.Colors.Panel
	drawerFrame.BackgroundTransparency = 0.05
	drawerFrame.Visible = false
	drawerFrame.Parent = gui
	UiTheme.ApplyCorner(drawerFrame, 14)
	UiTheme.ApplyStroke(drawerFrame, UiTheme.Colors.Gold, 1.6, 0.2)

	drawerTitle = Instance.new("TextLabel")
	drawerTitle.Size = UDim2.new(1, -46, 0, 28)
	drawerTitle.Position = UDim2.fromOffset(12, 6)
	drawerTitle.BackgroundTransparency = 1
	drawerTitle.Font = Enum.Font.GothamBlack
	drawerTitle.TextXAlignment = Enum.TextXAlignment.Left
	drawerTitle.TextColor3 = UiTheme.Colors.Gold
	drawerTitle.TextSize = 14
	drawerTitle.Parent = drawerFrame

	local closeDrawer = UiTheme.MakeButton(drawerFrame, "X", UDim2.fromOffset(30, 26), UDim2.new(1, -38, 0, 7), UiTheme.Colors.Crimson, 12)
	closeDrawer.Activated:Connect(function()
		if drawerFrame then
			drawerFrame.Visible = false
		end
	end)

	tabRow = Instance.new("Frame")
	tabRow.Size = UDim2.new(1, -16, 0, 30)
	tabRow.Position = UDim2.fromOffset(8, 36)
	tabRow.BackgroundTransparency = 1
	tabRow.Visible = false
	tabRow.Parent = drawerFrame

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 4)
	tabLayout.Parent = tabRow

	drawerList = Instance.new("ScrollingFrame")
	drawerList.Size = UDim2.new(1, -16, 1, -78)
	drawerList.Position = UDim2.fromOffset(8, 70)
	drawerList.BackgroundTransparency = 1
	drawerList.CanvasSize = UDim2.fromOffset(0, 0)
	drawerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	drawerList.ScrollBarThickness = 4
	drawerList.Parent = drawerFrame

	local dlLayout = Instance.new("UIListLayout")
	dlLayout.Padding = UDim.new(0, 6)
	dlLayout.Parent = drawerList

	local function populateCraftTier(tier: number)
		if not drawerList then
			return
		end
		clearDrawer()
		for recipeId, recipe in pairs(CraftingRecipes) do
			if recipe.Tier == tier then
				local b = UiTheme.MakeButton(
					drawerList,
					("%s\n%s"):format(recipe.DisplayName, formatCost(recipe.Ingredients)),
					UDim2.new(1, -6, 0, 46),
					UDim2.new(),
					Color3.fromRGB(60, 78, 54),
					11
				)
				b.Activated:Connect(function()
					local res = craftFunc:InvokeServer(recipeId)
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			end
		end
	end

	local function openCraftDrawer()
		if not drawerFrame or not drawerTitle or not tabRow then
			return
		end
		drawerTitle.Text = "Üretim Atölyesi"
		for _, ch in ipairs(tabRow:GetChildren()) do
			if ch:IsA("TextButton") then
				ch:Destroy()
			end
		end
		tabRow.Visible = true
		local tabs = {
			{ Tier = 1, Label = "Hızlı" },
			{ Tier = 2, Label = "Masa" },
			{ Tier = 3, Label = "Ocak/Sunak" },
		}
		for _, t in ipairs(tabs) do
			local tb = UiTheme.MakeButton(tabRow, t.Label, UDim2.fromOffset(86, 28), UDim2.new(), UiTheme.Colors.PanelSoft, 11)
			tb.Activated:Connect(function()
				populateCraftTier(t.Tier)
			end)
		end
		populateCraftTier(1)
		drawerFrame.Visible = true
		UiTheme.PopIn(drawerFrame, UDim2.fromOffset(286, 298), 0.2)
	end

	local function openBuildDrawer()
		if not drawerFrame or not drawerTitle or not drawerList or not tabRow then
			return
		end
		drawerTitle.Text = "Yapı Planları"
		tabRow.Visible = false
		clearDrawer()
		for bpId, bp in pairs(Blueprints) do
			local b = UiTheme.MakeButton(
				drawerList,
				("%s (Çağ %d)\n%s"):format(bp.DisplayName, bp.RequiredEra, formatCost(bp.Cost)),
				UDim2.new(1, -6, 0, 46),
				UDim2.new(),
				Color3.fromRGB(72, 62, 98),
				11
			)
			b.Activated:Connect(function()
				callbacks.OnSelectBlueprint(bpId)
				showToast(bp.DisplayName .. " seçildi! (R: döndür, E/Tıkla: kur)")
				if drawerFrame then
					drawerFrame.Visible = false
				end
			end)
		end
		drawerFrame.Visible = true
		UiTheme.PopIn(drawerFrame, UDim2.fromOffset(286, 298), 0.2)
	end

	local function openClanDrawer()
		if not drawerFrame or not drawerTitle or not drawerList or not tabRow then
			return
		end
		drawerTitle.Text = "Klan & Çağ"
		tabRow.Visible = false
		clearDrawer()

		local createBtn = UiTheme.MakeButton(drawerList, "Yeni Klan Kur", UDim2.new(1, -6, 0, 42), UDim2.new(), UiTheme.Colors.Amber, 13)
		createBtn.Activated:Connect(function()
			local res = clanActionFunc:InvokeServer("Create", localPlayer.Name .. " Birliği")
			if res and res.Message then
				showToast(res.Message)
			end
		end)

		local upgradeBtn = UiTheme.MakeButton(drawerList, "Çağ Atlat (Taş→Demir→Kale)", UDim2.new(1, -6, 0, 42), UDim2.new(), UiTheme.Colors.Steel, 12)
		upgradeBtn.Activated:Connect(function()
			local res = clanActionFunc:InvokeServer("UpgradeEra")
			if res and res.Message then
				showToast(res.Message)
			end
		end)

		local leaveBtn = UiTheme.MakeButton(drawerList, "Klandan Ayrıl", UDim2.new(1, -6, 0, 38), UDim2.new(), UiTheme.Colors.Crimson, 12)
		leaveBtn.Activated:Connect(function()
			local res = clanActionFunc:InvokeServer("Leave")
			if res and res.Message then
				showToast(res.Message)
			end
		end)

		drawerFrame.Visible = true
		UiTheme.PopIn(drawerFrame, UDim2.fromOffset(286, 298), 0.2)
	end

	craftBtn.Activated:Connect(openCraftDrawer)
	buildBtn.Activated:Connect(openBuildDrawer)
	clanBtn.Activated:Connect(openClanDrawer)

	-- Alt sag buyutulmus dokunmatik savas dugmeleri
	local atkBtn = UiTheme.MakeButton(gui, "SALDIRI", UDim2.fromOffset(88, 58), UDim2.new(1, -100, 1, -72), UiTheme.Colors.Crimson, 13)
	atkBtn.Activated:Connect(function()
		if callbacks.OnPlayAnimation then
			local w = localPlayer:GetAttribute("EquippedWeapon")
			callbacks.OnPlayAnimation(if w == "Yay" then "BowDraw" else "Attack")
		end
		combatAttackRemote:FireServer(false)
	end)

	local heavyBtn = UiTheme.MakeButton(gui, "AĞIR", UDim2.fromOffset(70, 46), UDim2.new(1, -178, 1, -60), Color3.fromRGB(138, 52, 46), 12)
	heavyBtn.Activated:Connect(function()
		if callbacks.OnPlayAnimation then
			callbacks.OnPlayAnimation("Heavy")
		end
		combatAttackRemote:FireServer(true)
	end)

	local skillBtn = UiTheme.MakeButton(gui, "YETENEK", UDim2.fromOffset(96, 46), UDim2.new(1, -108, 1, -126), UiTheme.Colors.Amber, 12)
	skillBtn.Activated:Connect(function()
		if callbacks.OnPlayAnimation then
			local r = Races[(localPlayer:GetAttribute("SelectedRace") :: string?) or "Insan"]
			callbacks.OnPlayAnimation("RaceSkill", if r then r.SkillId else "SavasNarasi")
		end
		raceSkillRemote:FireServer()
	end)

	local dashBtn = UiTheme.MakeButton(gui, "DASH", UDim2.fromOffset(68, 40), UDim2.new(1, -184, 1, -118), Color3.fromRGB(58, 128, 134), 11)
	dashBtn.Activated:Connect(function()
		if callbacks.OnPlayAnimation then
			callbacks.OnPlayAnimation("Dash")
		end
		combatActionRemote:FireServer("Dash")
	end)

	local parryBtn = UiTheme.MakeButton(gui, "PARRY", UDim2.fromOffset(68, 40), UDim2.new(1, -260, 1, -118), UiTheme.Colors.Steel, 11)
	parryBtn.Activated:Connect(function()
		if callbacks.OnPlayAnimation then
			callbacks.OnPlayAnimation("Parry")
		end
		combatActionRemote:FireServer("Parry")
	end)

	-- Alt orta silah secici
	local weaponRow = Instance.new("Frame")
	weaponRow.Size = UDim2.fromOffset(312, 38)
	weaponRow.Position = UDim2.new(0.5, 0, 1, -50)
	weaponRow.AnchorPoint = Vector2.new(0.5, 0)
	weaponRow.BackgroundTransparency = 1
	weaponRow.Parent = gui

	local wrLayout = Instance.new("UIListLayout")
	wrLayout.FillDirection = Enum.FillDirection.Horizontal
	wrLayout.Padding = UDim.new(0, 6)
	wrLayout.Parent = weaponRow

	for _, wid in ipairs({ "Mizrak", "KilicKalkan", "Balta", "Yay" }) do
		local w = GameConfig.WEAPONS[wid]
		local wb = UiTheme.MakeButton(weaponRow, w.DisplayName, UDim2.fromOffset(73, 36), UDim2.new(), UiTheme.Colors.PanelSoft, 11)
		wb.Activated:Connect(function()
			equipWeaponRemote:FireServer(wid)
			showToast(w.DisplayName .. " kuşanıldı.")
		end)
	end

	local function updateStats()
		if mantarLabel then
			local m = localPlayer:GetAttribute("Mantar") or 0
			local inSafe = localPlayer:GetAttribute("InSafeZone") == true
			local tag = if inSafe then " (SafeZone)" else ""
			mantarLabel.Text = ("🍄 Mantar: %s%s"):format(tostring(m), tag)
		end
		if ageLabel then
			local a = localPlayer:GetAttribute("Age") or GameConfig.GROWTH.StartingAge
			local st = (localPlayer:GetAttribute("AgeStage") :: string?) or "Çocuk"
			ageLabel.Text = ("⏳ %d Yaş • %s"):format(a, st)
		end
		if clanPillText then
			local cName = (localPlayer:GetAttribute("ClanName") :: string?) or "Klansız"
			local eraId = (localPlayer:GetAttribute("ClanEra") :: number?) or 1
			local eraName = GameConfig.ERAS[eraId] and GameConfig.ERAS[eraId].DisplayName or "Taş Çağı"
			clanPillText.Text = ("Klan: %s  •  %s"):format(cName, eraName)
		end
		local rId = (localPlayer:GetAttribute("SelectedRace") :: string?) or "Insan"
		local rDef = Races[rId]
		if rDef then
			skillBtn.Text = rDef.SkillName
		end
	end

	localPlayer:GetAttributeChangedSignal("Mantar"):Connect(updateStats)
	localPlayer:GetAttributeChangedSignal("Age"):Connect(updateStats)
	localPlayer:GetAttributeChangedSignal("AgeStage"):Connect(updateStats)
	localPlayer:GetAttributeChangedSignal("InSafeZone"):Connect(updateStats)
	localPlayer:GetAttributeChangedSignal("ClanName"):Connect(updateStats)
	localPlayer:GetAttributeChangedSignal("ClanEra"):Connect(updateStats)
	localPlayer:GetAttributeChangedSignal("SelectedRace"):Connect(updateStats)

	local function bindCharacter(char: Model)
		local hum = char:WaitForChild("Humanoid", 5) :: Humanoid?
		if not hum then
			return
		end
		local function refreshHp()
			if hpFill and hpText then
				local ratio = if hum.MaxHealth > 0 then math.clamp(hum.Health / hum.MaxHealth, 0, 1) else 0
				hpFill.Size = UDim2.fromScale(ratio, 1)
				hpText.Text = ("%d / %d"):format(math.floor(hum.Health), math.floor(hum.MaxHealth))
				if ratio > 0.55 then
					hpFill.BackgroundColor3 = UiTheme.Colors.HpGreen
				elseif ratio > 0.28 then
					hpFill.BackgroundColor3 = UiTheme.Colors.Gold
				else
					hpFill.BackgroundColor3 = UiTheme.Colors.HpRed
				end
			end
		end
		hum.HealthChanged:Connect(refreshHp)
		hum:GetPropertyChangedSignal("MaxHealth"):Connect(refreshHp)
		refreshHp()
	end

	if localPlayer.Character then
		bindCharacter(localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(bindCharacter)

	notifyRemote.OnClientEvent:Connect(function(msg: string)
		showToast(msg)
	end)

	updateStats()
end

return HudController
