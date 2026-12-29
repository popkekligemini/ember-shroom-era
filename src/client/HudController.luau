--!strict
-- HudController.luau
-- Kompakt mobil uyumlu HUD: HP, Mantar, Klan/Çağ çubuğu, silah ve ırk yeteneği düğmeleri,
-- Üretim (Crafting), Blueprint/İnşa ve Menü geçiş düğmeleri.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Races = require(Shared:WaitForChild("Races"))
local CraftingRecipes = require(Shared:WaitForChild("CraftingRecipes"))
local Blueprints = require(Shared:WaitForChild("Blueprints"))

local HudController = {}

local localPlayer = Players.LocalPlayer
local screenGui: ScreenGui? = nil
local hpLabel: TextLabel? = nil
local mantarLabel: TextLabel? = nil
local clanLabel: TextLabel? = nil
local toastLabel: TextLabel? = nil
local drawerFrame: Frame? = nil
local drawerTitle: TextLabel? = nil
local drawerList: ScrollingFrame? = nil

local function makeCorner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function makeButton(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.TextColor3 = Color3.fromRGB(252, 244, 228)
	b.TextSize = 13
	b.TextWrapped = true
	b.Parent = parent
	makeCorner(b, 10)
	return b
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
		if ch:IsA("TextButton") or ch:IsA("TextLabel") then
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

	-- Üst sol durum kartı
	local statusCard = Instance.new("Frame")
	statusCard.Size = UDim2.fromOffset(230, 74)
	statusCard.Position = UDim2.fromOffset(12, 12)
	statusCard.BackgroundColor3 = Color3.fromRGB(38, 30, 24)
	statusCard.BackgroundTransparency = 0.16
	statusCard.Parent = gui
	makeCorner(statusCard, 12)

	hpLabel = Instance.new("TextLabel")
	hpLabel.Size = UDim2.new(1, -16, 0, 22)
	hpLabel.Position = UDim2.fromOffset(10, 6)
	hpLabel.BackgroundTransparency = 1
	hpLabel.Font = Enum.Font.GothamBold
	hpLabel.TextXAlignment = Enum.TextXAlignment.Left
	hpLabel.TextColor3 = Color3.fromRGB(252, 118, 98)
	hpLabel.TextSize = 14
	hpLabel.Text = "HP: 100/100"
	hpLabel.Parent = statusCard

	mantarLabel = Instance.new("TextLabel")
	mantarLabel.Size = UDim2.new(1, -16, 0, 20)
	mantarLabel.Position = UDim2.fromOffset(10, 28)
	mantarLabel.BackgroundTransparency = 1
	mantarLabel.Font = Enum.Font.GothamSemibold
	mantarLabel.TextXAlignment = Enum.TextXAlignment.Left
	mantarLabel.TextColor3 = Color3.fromRGB(252, 192, 92)
	mantarLabel.TextSize = 13
	mantarLabel.Text = "🍄 Mantar: 0"
	mantarLabel.Parent = statusCard

	clanLabel = Instance.new("TextLabel")
	clanLabel.Size = UDim2.new(1, -16, 0, 20)
	clanLabel.Position = UDim2.fromOffset(10, 48)
	clanLabel.BackgroundTransparency = 1
	clanLabel.Font = Enum.Font.Gotham
	clanLabel.TextXAlignment = Enum.TextXAlignment.Left
	clanLabel.TextColor3 = Color3.fromRGB(218, 208, 188)
	clanLabel.TextSize = 12
	clanLabel.Text = "Klan: Klansız | Taş Çağı"
	clanLabel.Parent = statusCard

	-- Üst orta bildirim etiketi
	toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.fromOffset(320, 32)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 14)
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.BackgroundColor3 = Color3.fromRGB(48, 38, 28)
	toastLabel.BackgroundTransparency = 0.12
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextColor3 = Color3.fromRGB(250, 218, 134)
	toastLabel.TextSize = 14
	toastLabel.Visible = false
	toastLabel.Parent = gui
	makeCorner(toastLabel, 10)

	-- Sağ üst menü / panel düğmeleri
	local menuBtn = makeButton(gui, "Menü", UDim2.fromOffset(66, 36), UDim2.new(1, -78, 0, 12), Color3.fromRGB(98, 72, 48))
	menuBtn.Activated:Connect(function()
		callbacks.OnSelectBlueprint(nil)
		callbacks.OnOpenMenu()
	end)

	local craftBtn = makeButton(gui, "Üretim", UDim2.fromOffset(72, 36), UDim2.new(1, -158, 0, 12), Color3.fromRGB(78, 98, 68))
	local buildBtn = makeButton(gui, "İnşa", UDim2.fromOffset(66, 36), UDim2.new(1, -232, 0, 12), Color3.fromRGB(88, 78, 118))
	local clanBtn = makeButton(gui, "Klan", UDim2.fromOffset(66, 36), UDim2.new(1, -306, 0, 12), Color3.fromRGB(134, 84, 52))

	-- Yan çekmece (Üretim / Blueprint / Klan)
	drawerFrame = Instance.new("Frame")
	drawerFrame.Size = UDim2.fromOffset(250, 270)
	drawerFrame.Position = UDim2.new(1, -262, 0, 56)
	drawerFrame.BackgroundColor3 = Color3.fromRGB(38, 30, 24)
	drawerFrame.BackgroundTransparency = 0.08
	drawerFrame.Visible = false
	drawerFrame.Parent = gui
	makeCorner(drawerFrame, 12)

	drawerTitle = Instance.new("TextLabel")
	drawerTitle.Size = UDim2.new(1, -44, 0, 28)
	drawerTitle.Position = UDim2.fromOffset(10, 6)
	drawerTitle.BackgroundTransparency = 1
	drawerTitle.Font = Enum.Font.GothamBold
	drawerTitle.TextXAlignment = Enum.TextXAlignment.Left
	drawerTitle.TextColor3 = Color3.fromRGB(246, 206, 128)
	drawerTitle.TextSize = 14
	drawerTitle.Parent = drawerFrame

	local closeDrawer = makeButton(drawerFrame, "X", UDim2.fromOffset(28, 24), UDim2.new(1, -34, 0, 8), Color3.fromRGB(142, 62, 54))
	closeDrawer.Activated:Connect(function()
		if drawerFrame then
			drawerFrame.Visible = false
		end
	end)

	drawerList = Instance.new("ScrollingFrame")
	drawerList.Size = UDim2.new(1, -16, 1, -44)
	drawerList.Position = UDim2.fromOffset(8, 38)
	drawerList.BackgroundTransparency = 1
	drawerList.CanvasSize = UDim2.fromOffset(0, 0)
	drawerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	drawerList.ScrollBarThickness = 4
	drawerList.Parent = drawerFrame

	local dlLayout = Instance.new("UIListLayout")
	dlLayout.Padding = UDim.new(0, 6)
	dlLayout.Parent = drawerList

	local function openCraftDrawer()
		if not drawerFrame or not drawerTitle or not drawerList then
			return
		end
		drawerTitle.Text = "Üretim (3 Kademe)"
		clearDrawer()
		for recipeId, recipe in pairs(CraftingRecipes) do
			local b = makeButton(drawerList, ("[T%d] %s"):format(recipe.Tier, recipe.DisplayName), UDim2.new(1, -6, 0, 36), UDim2.new(), Color3.fromRGB(64, 78, 56))
			b.Activated:Connect(function()
				local res = craftFunc:InvokeServer(recipeId)
				if res and res.Message then
					showToast(res.Message)
				end
			end)
		end
		drawerFrame.Visible = true
	end

	local function openBuildDrawer()
		if not drawerFrame or not drawerTitle or not drawerList then
			return
		end
		drawerTitle.Text = "Yapı Planları"
		clearDrawer()
		for bpId, bp in pairs(Blueprints) do
			local b = makeButton(drawerList, ("%s (Çağ %d)"):format(bp.DisplayName, bp.RequiredEra), UDim2.new(1, -6, 0, 36), UDim2.new(), Color3.fromRGB(74, 66, 98))
			b.Activated:Connect(function()
				callbacks.OnSelectBlueprint(bpId)
				showToast(bp.DisplayName .. " seçildi! Dokun/Tıkla ile yerleştir.")
				if drawerFrame then
					drawerFrame.Visible = false
				end
			end)
		end
		drawerFrame.Visible = true
	end

	local function openClanDrawer()
		if not drawerFrame or not drawerTitle or not drawerList then
			return
		end
		drawerTitle.Text = "Klan & Çağ Yönetimi"
		clearDrawer()

		local createBtn = makeButton(drawerList, "Yeni Klan Kur", UDim2.new(1, -6, 0, 38), UDim2.new(), Color3.fromRGB(168, 108, 48))
		createBtn.Activated:Connect(function()
			local res = clanActionFunc:InvokeServer("Create", localPlayer.Name .. " Birliği")
			if res and res.Message then
				showToast(res.Message)
			end
		end)

		local upgradeBtn = makeButton(drawerList, "Çağ Atlat (Taş→Demir→Kale)", UDim2.new(1, -6, 0, 38), UDim2.new(), Color3.fromRGB(68, 128, 168))
		upgradeBtn.Activated:Connect(function()
			local res = clanActionFunc:InvokeServer("UpgradeEra")
			if res and res.Message then
				showToast(res.Message)
			end
		end)

		local leaveBtn = makeButton(drawerList, "Klandan Ayrıl", UDim2.new(1, -6, 0, 34), UDim2.new(), Color3.fromRGB(134, 58, 52))
		leaveBtn.Activated:Connect(function()
			local res = clanActionFunc:InvokeServer("Leave")
			if res and res.Message then
				showToast(res.Message)
			end
		end)

		drawerFrame.Visible = true
	end

	craftBtn.Activated:Connect(openCraftDrawer)
	buildBtn.Activated:Connect(openBuildDrawer)
	clanBtn.Activated:Connect(openClanDrawer)

	-- Alt sağ dokunmatik savaş düğmeleri
	local atkBtn = makeButton(gui, "SALDIRI", UDim2.fromOffset(78, 52), UDim2.new(1, -90, 1, -66), Color3.fromRGB(178, 68, 56))
	atkBtn.Activated:Connect(function()
		combatAttackRemote:FireServer(false)
	end)

	local heavyBtn = makeButton(gui, "AĞIR", UDim2.fromOffset(66, 44), UDim2.new(1, -166, 1, -58), Color3.fromRGB(142, 54, 48))
	heavyBtn.Activated:Connect(function()
		combatAttackRemote:FireServer(true)
	end)

	local skillBtn = makeButton(gui, "IRK YETENEK", UDim2.fromOffset(88, 44), UDim2.new(1, -100, 1, -120), Color3.fromRGB(204, 142, 48))
	skillBtn.Activated:Connect(function()
		raceSkillRemote:FireServer()
	end)

	local dashBtn = makeButton(gui, "DASH", UDim2.fromOffset(64, 36), UDim2.new(1, -172, 1, -112), Color3.fromRGB(64, 128, 134))
	dashBtn.Activated:Connect(function()
		combatActionRemote:FireServer("Dash")
	end)

	local parryBtn = makeButton(gui, "PARRY", UDim2.fromOffset(64, 36), UDim2.new(1, -244, 1, -112), Color3.fromRGB(92, 112, 148))
	parryBtn.Activated:Connect(function()
		combatActionRemote:FireServer("Parry")
	end)

	-- Alt orta hızlı silah değiştirme çubuğu
	local weaponRow = Instance.new("Frame")
	weaponRow.Size = UDim2.fromOffset(296, 36)
	weaponRow.Position = UDim2.new(0.5, 0, 1, -48)
	weaponRow.AnchorPoint = Vector2.new(0.5, 0)
	weaponRow.BackgroundTransparency = 1
	weaponRow.Parent = gui

	local wrLayout = Instance.new("UIListLayout")
	wrLayout.FillDirection = Enum.FillDirection.Horizontal
	wrLayout.Padding = UDim.new(0, 6)
	wrLayout.Parent = weaponRow

	for _, wid in ipairs({ "Mizrak", "KilicKalkan", "Balta", "Yay" }) do
		local w = GameConfig.WEAPONS[wid]
		local wb = makeButton(weaponRow, w.DisplayName, UDim2.fromOffset(70, 34), UDim2.new(), Color3.fromRGB(58, 52, 46))
		wb.Activated:Connect(function()
			equipWeaponRemote:FireServer(wid)
			showToast(w.DisplayName .. " kuşanıldı.")
		end)
	end

	-- Attribute dinleyicileri
	local function updateStats()
		if mantarLabel then
			local m = localPlayer:GetAttribute("Mantar") or 0
			local inSafe = localPlayer:GetAttribute("InSafeZone") == true
			local tag = if inSafe then " (SafeZone - Duraklı)" else ""
			mantarLabel.Text = ("🍄 Mantar: %s%s"):format(tostring(m), tag)
		end
		if clanLabel then
			local cName = (localPlayer:GetAttribute("ClanName") :: string?) or "Klansız"
			local eraId = (localPlayer:GetAttribute("ClanEra") :: number?) or 1
			local eraName = GameConfig.ERAS[eraId] and GameConfig.ERAS[eraId].DisplayName or "Taş Çağı"
			clanLabel.Text = ("Klan: %s | %s"):format(cName, eraName)
		end
		local rId = (localPlayer:GetAttribute("SelectedRace") :: string?) or "Insan"
		local rDef = Races[rId]
		if rDef then
			skillBtn.Text = rDef.SkillName
		end
	end

	localPlayer:GetAttributeChangedSignal("Mantar"):Connect(updateStats)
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
			if hpLabel then
				hpLabel.Text = ("HP: %d / %d"):format(math.floor(hum.Health), math.floor(hum.MaxHealth))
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
