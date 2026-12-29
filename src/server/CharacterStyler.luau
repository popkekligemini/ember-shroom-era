--!strict
-- CharacterStyler.luau (v0.2 — yumusak yuvarlatilmis geometriler)
-- Blocky olmayan yuvarlak/silindir/kure R15 irk aksesuarlari ve BillboardGui isimlik.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Races = require(Shared:WaitForChild("Races"))

local CharacterStyler = {}

local function clearCustom(character: Model)
	for _, ch in ipairs(character:GetChildren()) do
		if ch.Name == "EmberRaceVisuals" or ch.Name == "EmberNameplate" then
			ch:Destroy()
		end
	end
end

local function attachPart(folder: Folder, target: BasePart, props: {
	Name: string,
	Size: Vector3,
	Offset: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	MeshType: Enum.MeshType?,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Shape = props.Shape or Enum.PartType.Block
	p.CanCollide = false
	p.Massless = true
	p.CFrame = target.CFrame * props.Offset
	if props.MeshType then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = props.MeshType
		mesh.Parent = p
	end
	p.Parent = folder

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = target
	weld.Part1 = p
	weld.Parent = p
	return p
end

local function buildNameplate(player: Player, character: Model, head: BasePart, hum: Humanoid, raceDef: any)
	local bb = Instance.new("BillboardGui")
	bb.Name = "EmberNameplate"
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(180, 52)
	bb.StudsOffset = Vector3.new(0, 3.1, 0)
	bb.MaxDistance = 75
	bb.AlwaysOnTop = false
	bb.Parent = character

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(28, 22, 18)
	bg.BackgroundTransparency = 0.25
	bg.BorderSizePixel = 0
	bg.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = raceDef.Colors.Accent
	stroke.Thickness = 1.3
	stroke.Transparency = 0.2
	stroke.Parent = bg

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -8, 0, 18)
	nameLbl.Position = UDim2.fromOffset(4, 2)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextColor3 = Color3.fromRGB(252, 240, 214)
	nameLbl.TextSize = 13
	nameLbl.Text = ("[%s] %s"):format(raceDef.DisplayName, player.DisplayName)
	nameLbl.Parent = bg

	local clanLbl = Instance.new("TextLabel")
	clanLbl.Size = UDim2.new(1, -8, 0, 14)
	clanLbl.Position = UDim2.fromOffset(4, 19)
	clanLbl.BackgroundTransparency = 1
	clanLbl.Font = Enum.Font.Gotham
	clanLbl.TextColor3 = Color3.fromRGB(238, 198, 108)
	clanLbl.TextSize = 11
	local function updateClan()
		local cName = (player:GetAttribute("ClanName") :: string?) or "Klansız"
		local eraId = (player:GetAttribute("ClanEra") :: number?) or 1
		local eraName = GameConfig.ERAS[eraId] and GameConfig.ERAS[eraId].DisplayName or "Taş Çağı"
		clanLbl.Text = ("%s • %s"):format(cName, eraName)
	end
	updateClan()
	clanLbl.Parent = bg

	player:GetAttributeChangedSignal("ClanName"):Connect(function()
		if bb.Parent then
			updateClan()
		end
	end)
	player:GetAttributeChangedSignal("ClanEra"):Connect(function()
		if bb.Parent then
			updateClan()
		end
	end)

	local hpBack = Instance.new("Frame")
	hpBack.Size = UDim2.new(1, -14, 0, 7)
	hpBack.Position = UDim2.fromOffset(7, 38)
	hpBack.BackgroundColor3 = Color3.fromRGB(52, 34, 30)
	hpBack.BorderSizePixel = 0
	hpBack.Parent = bg
	local hpCorner = Instance.new("UICorner")
	hpCorner.CornerRadius = UDim.new(0, 4)
	hpCorner.Parent = hpBack

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = Color3.fromRGB(224, 78, 64)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBack
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = hpFill

	local function refreshHp()
		local ratio = if hum.MaxHealth > 0 then math.clamp(hum.Health / hum.MaxHealth, 0, 1) else 0
		hpFill.Size = UDim2.fromScale(ratio, 1)
	end
	hum.HealthChanged:Connect(refreshHp)
	hum:GetPropertyChangedSignal("MaxHealth"):Connect(refreshHp)
	refreshHp()
end

function CharacterStyler.ApplyRace(player: Player, character: Model)
	local raceId = (player:GetAttribute("SelectedRace") :: string?) or "Insan"
	local race = Races[raceId] or Races.Insan

	local hum = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5) :: Humanoid?
	if not hum then
		return
	end

	clearCustom(character)

	hum.MaxHealth = race.MaxHealth
	hum.Health = race.MaxHealth
	hum.WalkSpeed = race.WalkSpeed

	for _, sName in ipairs({ "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" }) do
		local val = hum:FindFirstChild(sName) :: NumberValue?
		if not val then
			val = Instance.new("NumberValue")
			val.Name = sName
			val.Parent = hum
		end
		val.Value = (race.Scale :: any)[sName] or 1.0
	end

	local bodyColors = character:FindFirstChildOfClass("BodyColors")
	if bodyColors then
		bodyColors.HeadColor3 = race.Colors.Skin
		bodyColors.LeftArmColor3 = race.Colors.Skin
		bodyColors.RightArmColor3 = race.Colors.Skin
		bodyColors.TorsoColor3 = race.Colors.Primary
		bodyColors.LeftLegColor3 = race.Colors.Accent
		bodyColors.RightLegColor3 = race.Colors.Accent
	end

	local head = character:FindFirstChild("Head") :: BasePart?
	local torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
	local leftArm = (character:FindFirstChild("LeftUpperArm") or character:FindFirstChild("Left Arm")) :: BasePart?
	local rightArm = (character:FindFirstChild("RightUpperArm") or character:FindFirstChild("Right Arm")) :: BasePart?

	local folder = Instance.new("Folder")
	folder.Name = "EmberRaceVisuals"
	folder.Parent = character

	if raceId == "Insan" then
		-- Yuvarlak sovalye omuzluklari, kraliyet pelerini, altin kemer
		for _, arm in ipairs({ leftArm, rightArm }) do
			if arm then
				attachPart(folder, arm, {
					Name = "YuvarlakOmuzluk",
					Size = Vector3.new(1.38, 0.85, 1.38),
					Offset = CFrame.new(0, 0.52, 0),
					Color = race.Colors.Metal,
					Material = Enum.Material.Metal,
					MeshType = Enum.MeshType.Sphere,
				})
				attachPart(folder, arm, {
					Name = "OmuzlukSerit",
					Size = Vector3.new(1.42, 0.24, 1.42),
					Offset = CFrame.new(0, 0.36, 0),
					Color = race.Colors.Accent,
					Material = Enum.Material.Metal,
					MeshType = Enum.MeshType.Cylinder,
				})
			end
		end
		if torso then
			attachPart(folder, torso, {
				Name = "KraliyetPelerin",
				Size = Vector3.new(2.1, 2.9, 0.28),
				Offset = CFrame.new(0, -0.4, 0.7) * CFrame.Angles(math.rad(10), 0, 0),
				Color = race.Colors.Primary,
				MeshType = Enum.MeshType.Sphere,
			})
			attachPart(folder, torso, {
				Name = "KemerToka",
				Size = Vector3.new(0.7, 0.55, 0.35),
				Offset = CFrame.new(0, -0.75, -0.62),
				Color = race.Colors.Accent,
				Material = Enum.Material.Metal,
				MeshType = Enum.MeshType.Sphere,
			})
		end
	elseif raceId == "Ork" then
		-- Kavisli disler, yuvarlak dikenli omuzluk, savas kusagi
		if head then
			for _, sx in ipairs({ -0.32, 0.32 }) do
				attachPart(folder, head, {
					Name = "KavisliDis",
					Size = Vector3.new(0.24, 0.58, 0.24),
					Offset = CFrame.new(sx, -0.32, -0.62) * CFrame.Angles(math.rad(-26), 0, 0),
					Color = Color3.fromRGB(246, 238, 212),
					MeshType = Enum.MeshType.Sphere,
				})
			end
		end
		for _, arm in ipairs({ leftArm, rightArm }) do
			if arm then
				attachPart(folder, arm, {
					Name = "YuvarlakDikenliOmuzluk",
					Size = Vector3.new(1.55, 1.0, 1.55),
					Offset = CFrame.new(0, 0.54, 0),
					Color = race.Colors.Metal,
					Material = Enum.Material.Metal,
					MeshType = Enum.MeshType.Sphere,
				})
				attachPart(folder, arm, {
					Name = "OmuzBoynuz",
					Size = Vector3.new(0.32, 0.95, 0.32),
					Offset = CFrame.new(0, 1.15, 0) * CFrame.Angles(0, 0, math.rad(14)),
					Color = Color3.fromRGB(218, 208, 192),
					MeshType = Enum.MeshType.Sphere,
				})
			end
		end
		if torso then
			attachPart(folder, torso, {
				Name = "SavasKusagi",
				Size = Vector3.new(2.35, 0.55, 1.38),
				Offset = CFrame.new(0, -0.7, 0),
				Color = race.Colors.Accent,
				MeshType = Enum.MeshType.Sphere,
			})
		end
	elseif raceId == "Elf" then
		-- Konik sivri kulaklar, akici pelerin, kure mana kristali
		if head then
			attachPart(folder, head, {
				Name = "SolKulak",
				Size = Vector3.new(0.24, 0.32, 1.05),
				Offset = CFrame.new(-0.7, 0.12, 0.16) * CFrame.Angles(math.rad(22), math.rad(-28), 0),
				Color = race.Colors.Skin,
				MeshType = Enum.MeshType.Sphere,
			})
			attachPart(folder, head, {
				Name = "SagKulak",
				Size = Vector3.new(0.24, 0.32, 1.05),
				Offset = CFrame.new(0.7, 0.12, 0.16) * CFrame.Angles(math.rad(22), math.rad(28), 0),
				Color = race.Colors.Skin,
				MeshType = Enum.MeshType.Sphere,
			})
		end
		if torso then
			attachPart(folder, torso, {
				Name = "ElfPelerin",
				Size = Vector3.new(1.9, 3.1, 0.28),
				Offset = CFrame.new(0, -0.5, 0.62) * CFrame.Angles(math.rad(12), 0, 0),
				Color = race.Colors.Primary,
				MeshType = Enum.MeshType.Sphere,
			})
			attachPart(folder, torso, {
				Name = "ManaKristali",
				Size = Vector3.new(0.62, 0.78, 0.62),
				Offset = CFrame.new(0, 0.35, -0.62),
				Color = Color3.fromRGB(118, 248, 198),
				Material = Enum.Material.Neon,
				MeshType = Enum.MeshType.Sphere,
			})
		end
	elseif raceId == "Cuce" then
		-- Yuvarlak orgulu sakal bukleleri, kubbeli bronz migfer, dovme kemer
		if head then
			attachPart(folder, head, {
				Name = "SakalAna",
				Size = Vector3.new(1.25, 1.45, 0.72),
				Offset = CFrame.new(0, -0.62, -0.45),
				Color = Color3.fromRGB(142, 78, 34),
				MeshType = Enum.MeshType.Sphere,
			})
			for _, sx in ipairs({ -0.35, 0.35 }) do
				attachPart(folder, head, {
					Name = "SakalBukle",
					Size = Vector3.new(0.42, 0.82, 0.42),
					Offset = CFrame.new(sx, -1.18, -0.52),
					Color = Color3.fromRGB(128, 68, 28),
					MeshType = Enum.MeshType.Sphere,
				})
			end
			attachPart(folder, head, {
				Name = "MigferKubbe",
				Size = Vector3.new(1.42, 0.95, 1.42),
				Offset = CFrame.new(0, 0.46, 0),
				Color = race.Colors.Metal,
				Material = Enum.Material.Metal,
				MeshType = Enum.MeshType.Sphere,
			})
			attachPart(folder, head, {
				Name = "MigferTepelik",
				Size = Vector3.new(0.32, 0.62, 1.2),
				Offset = CFrame.new(0, 0.92, 0),
				Color = race.Colors.Accent,
				Material = Enum.Material.Metal,
				MeshType = Enum.MeshType.Sphere,
			})
		end
		if torso then
			attachPart(folder, torso, {
				Name = "DovmeKemer",
				Size = Vector3.new(2.28, 0.62, 1.38),
				Offset = CFrame.new(0, -0.68, 0),
				Color = race.Colors.Metal,
				Material = Enum.Material.Metal,
				MeshType = Enum.MeshType.Sphere,
			})
		end
	end

	if head then
		buildNameplate(player, character, head, hum, race)
	end
end

return CharacterStyler
