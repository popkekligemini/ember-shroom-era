--!strict
-- CharacterStyler.luau (v0.3)
-- * Varsayilan Roblox avatar gorunumunu temizler (aksesuar, kiyafet, sac, yuz decal).
-- * Motor6D eklemlerini KORUR (AnimationController ile tam uyumlu).
-- * 4 irk icin ozel stilize SpecialMesh govde, zirh/cubbe, pelerin, goz/kas ve yuz ozellikleri kurar.
-- * Yas ve kademeli boy/oran buyumesi (hem R15 hem R6 guvenli fallback).
-- * Ustu isimlik (BillboardGui): DisplayName • Yas + irk/klan/cag + renk degistiren can cubugu.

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

local function stripDefaultAppearance(player: Player, character: Model)
	-- Roblox'un kendi kiyafet/aksesuar/sac/t-shirt ogelerini temizle
	pcall(function()
		player:ClearCharacterAppearance()
	end)
	for _, ch in ipairs(character:GetChildren()) do
		if ch:IsA("Accessory")
			or ch:IsA("Shirt")
			or ch:IsA("Pants")
			or ch:IsA("ShirtGraphic")
			or ch:IsA("CharacterMesh")
		then
			ch:Destroy()
		end
	end
	local head = character:FindFirstChild("Head")
	if head then
		for _, dec in ipairs(head:GetChildren()) do
			if dec:IsA("Decal") and dec.Name == "face" then
				dec:Destroy()
			end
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
	Transparency: number?,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Shape = props.Shape or Enum.PartType.Block
	p.Transparency = props.Transparency or 0
	p.CanCollide = false
	p.Massless = true
	p.CastShadow = false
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

local function buildStylizedFace(folder: Folder, head: BasePart, raceId: string, race: any)
	local eyeColor = Color3.fromRGB(72, 168, 232)
	local browColor = Color3.fromRGB(68, 48, 34)
	local browAngle = 0

	if raceId == "Ork" then
		eyeColor = Color3.fromRGB(255, 118, 48)
		browColor = Color3.fromRGB(46, 52, 34)
		browAngle = 14
	elseif raceId == "Elf" then
		eyeColor = Color3.fromRGB(118, 242, 186)
		browColor = Color3.fromRGB(224, 198, 128)
		browAngle = -6
	elseif raceId == "Cuce" then
		eyeColor = Color3.fromRGB(238, 182, 74)
		browColor = Color3.fromRGB(132, 72, 32)
		browAngle = 8
	end

	for _, sx in ipairs({ -0.22, 0.22 }) do
		-- Goz aki
		attachPart(folder, head, {
			Name = "GozAki",
			Size = Vector3.new(0.22, 0.18, 0.12),
			Offset = CFrame.new(sx, 0.08, -0.56),
			Color = Color3.fromRGB(246, 242, 236),
			MeshType = Enum.MeshType.Sphere,
		})
		-- Goz bebegi
		attachPart(folder, head, {
			Name = "GozBebegi",
			Size = Vector3.new(0.11, 0.12, 0.12),
			Offset = CFrame.new(sx, 0.08, -0.59),
			Color = eyeColor,
			Material = if raceId == "Elf" or raceId == "Ork" then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			MeshType = Enum.MeshType.Sphere,
		})
		-- Kas
		local tilt = if sx < 0 then math.rad(-browAngle) else math.rad(browAngle)
		attachPart(folder, head, {
			Name = "Kas",
			Size = Vector3.new(0.28, 0.07, 0.12),
			Offset = CFrame.new(sx, 0.22, -0.56) * CFrame.Angles(0, 0, tilt),
			Color = browColor,
			MeshType = Enum.MeshType.Sphere,
		})
	end

	-- Burun
	attachPart(folder, head, {
		Name = "Burun",
		Size = Vector3.new(0.14, 0.2, 0.18),
		Offset = CFrame.new(0, -0.04, -0.58),
		Color = race.Colors.Skin:Lerp(Color3.fromRGB(0, 0, 0), 0.12),
		MeshType = Enum.MeshType.Sphere,
	})
end

local function buildNameplate(player: Player, character: Model, head: BasePart, hum: Humanoid, raceDef: any)
	local bb = Instance.new("BillboardGui")
	bb.Name = "EmberNameplate"
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(204, 58)
	bb.StudsOffset = Vector3.new(0, 3.0, 0)
	bb.MaxDistance = 80
	bb.AlwaysOnTop = false
	bb.Parent = character

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(24, 18, 15)
	bg.BackgroundTransparency = 0.2
	bg.BorderSizePixel = 0
	bg.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = raceDef.Colors.Accent
	stroke.Thickness = 1.5
	stroke.Transparency = 0.15
	stroke.Parent = bg

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Name = "NameAgeLabel"
	nameLbl.Size = UDim2.new(1, -10, 0, 20)
	nameLbl.Position = UDim2.fromOffset(5, 3)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextColor3 = Color3.fromRGB(252, 240, 214)
	nameLbl.TextSize = 13
	nameLbl.Parent = bg

	local function updateNameAge()
		local ageVal = player:GetAttribute("Age")
		local ageNum = if type(ageVal) == "number" then math.floor(ageVal) else GameConfig.GROWTH.StartingAge
		nameLbl.Text = ("%s • %d Yaş"):format(player.DisplayName, ageNum)
	end

	local clanLbl = Instance.new("TextLabel")
	clanLbl.Name = "RaceClanLabel"
	clanLbl.Size = UDim2.new(1, -10, 0, 14)
	clanLbl.Position = UDim2.fromOffset(5, 22)
	clanLbl.BackgroundTransparency = 1
	clanLbl.Font = Enum.Font.GothamSemibold
	clanLbl.TextColor3 = Color3.fromRGB(238, 198, 108)
	clanLbl.TextSize = 11
	clanLbl.Parent = bg

	local function updateClan()
		local cName = (player:GetAttribute("ClanName") :: string?) or "Klansız"
		local eraId = (player:GetAttribute("ClanEra") :: number?) or 1
		local eraName = GameConfig.ERAS[eraId] and GameConfig.ERAS[eraId].DisplayName or "Taş Çağı"
		clanLbl.Text = ("%s • %s • %s"):format(raceDef.DisplayName, cName, eraName)
	end

	updateNameAge()
	updateClan()

	player:GetAttributeChangedSignal("Age"):Connect(function()
		if bb.Parent then
			updateNameAge()
		end
	end)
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
	hpBack.Size = UDim2.new(1, -16, 0, 8)
	hpBack.Position = UDim2.fromOffset(8, 42)
	hpBack.BackgroundColor3 = Color3.fromRGB(46, 30, 26)
	hpBack.BorderSizePixel = 0
	hpBack.Parent = bg
	local hpCorner = Instance.new("UICorner")
	hpCorner.CornerRadius = UDim.new(0, 4)
	hpCorner.Parent = hpBack

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = Color3.fromRGB(94, 212, 128)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBack
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = hpFill

	local function refreshHp()
		local ratio = if hum.MaxHealth > 0 then math.clamp(hum.Health / hum.MaxHealth, 0, 1) else 0
		hpFill.Size = UDim2.fromScale(ratio, 1)
		if ratio > 0.55 then
			hpFill.BackgroundColor3 = Color3.fromRGB(94, 212, 128)
		elseif ratio > 0.28 then
			hpFill.BackgroundColor3 = Color3.fromRGB(242, 186, 68)
		else
			hpFill.BackgroundColor3 = Color3.fromRGB(232, 74, 62)
		end
	end
	hum.HealthChanged:Connect(refreshHp)
	hum:GetPropertyChangedSignal("MaxHealth"):Connect(refreshHp)
	refreshHp()
end

function CharacterStyler.ApplyAgeScale(player: Player, character: Model, age: number, heightScaleOverride: number?)
	local raceId = (player:GetAttribute("SelectedRace") :: string?) or "Insan"
	local race = Races[raceId] or Races.Insan
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end

	local cfg = GameConfig.GROWTH
	local span = math.max(1, cfg.AdultAge - cfg.StartingAge)
	local t = math.clamp((age - cfg.StartingAge) / span, 0, 1)
	local eased = 1 - (1 - t) * (1 - t)
	local ageHeight = heightScaleOverride or (cfg.MinHeightScale + (cfg.MaxHeightScale - cfg.MinHeightScale) * eased)
	local ageWidth = 0.8 + 0.2 * eased
	local headYouthBoost = 1.12 - 0.12 * eased

	local rScale = race.Scale :: any
	local targetH = (rScale.BodyHeightScale or 1.0) * ageHeight
	local targetW = (rScale.BodyWidthScale or 1.0) * ageWidth
	local targetD = (rScale.BodyDepthScale or 1.0) * ageWidth
	local targetHead = (rScale.HeadScale or 1.0) * headYouthBoost

	if hum.RigType == Enum.HumanoidRigType.R15 then
		local scales = {
			BodyHeightScale = targetH,
			BodyWidthScale = targetW,
			BodyDepthScale = targetD,
			HeadScale = targetHead,
		}
		for sName, sVal in pairs(scales) do
			local nv = hum:FindFirstChild(sName) :: NumberValue?
			if not nv then
				nv = Instance.new("NumberValue")
				nv.Name = sName
				nv.Parent = hum
			end
			nv.Value = sVal
		end
	else
		-- R6 guvenli fallback: Model:ScaleTo ile zemine batmadan olcekleme
		local baseH = character:GetAttribute("BaseScaleApplied") :: number?
		if not baseH or math.abs(baseH - targetH) > 0.015 then
			pcall(function()
				character:ScaleTo(math.clamp(targetH, 0.65, 1.3))
			end)
			character:SetAttribute("BaseScaleApplied", targetH)
		end
	end

	-- Ust isimlik mesafesini boya gore dinamik ayarla
	local bb = character:FindFirstChild("EmberNameplate") :: BillboardGui?
	if bb then
		bb.StudsOffset = Vector3.new(0, 2.2 + targetH * 1.1, 0)
	end
end

function CharacterStyler.ApplyRace(player: Player, character: Model)
	local raceId = (player:GetAttribute("SelectedRace") :: string?) or "Insan"
	local race = Races[raceId] or Races.Insan

	local hum = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5) :: Humanoid?
	if not hum then
		return
	end

	-- Varsayilan Roblox avatar gorunumunu temizle (Motor6D eklemlerine dokunmaz)
	stripDefaultAppearance(player, character)
	clearCustom(character)

	hum.MaxHealth = race.MaxHealth
	hum.Health = race.MaxHealth
	hum.WalkSpeed = race.WalkSpeed
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

	local bodyColors = character:FindFirstChildOfClass("BodyColors")
	if not bodyColors then
		bodyColors = Instance.new("BodyColors")
		bodyColors.Parent = character
	end
	bodyColors.HeadColor3 = race.Colors.Skin
	bodyColors.LeftArmColor3 = race.Colors.Skin
	bodyColors.RightArmColor3 = race.Colors.Skin
	bodyColors.TorsoColor3 = race.Colors.Primary
	bodyColors.LeftLegColor3 = race.Colors.Accent
	bodyColors.RightLegColor3 = race.Colors.Accent

	local head = character:FindFirstChild("Head") :: BasePart?
	local torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
	local lowerTorso = character:FindFirstChild("LowerTorso") :: BasePart?
	local leftArm = (character:FindFirstChild("LeftUpperArm") or character:FindFirstChild("Left Arm")) :: BasePart?
	local rightArm = (character:FindFirstChild("RightUpperArm") or character:FindFirstChild("Right Arm")) :: BasePart?
	local leftLeg = (character:FindFirstChild("LeftLowerLeg") or character:FindFirstChild("Left Leg")) :: BasePart?
	local rightLeg = (character:FindFirstChild("RightLowerLeg") or character:FindFirstChild("Right Leg")) :: BasePart?

	local folder = Instance.new("Folder")
	folder.Name = "EmberRaceVisuals"
	folder.Parent = character

	-- Stili yuz (goz/kas/burun)
	if head then
		buildStylizedFace(folder, head, raceId, race)
	end

	-- Ortak yuvarlak botlar / cizmeler
	for _, leg in ipairs({ leftLeg, rightLeg }) do
		if leg then
			attachPart(folder, leg, {
				Name = "Bot",
				Size = Vector3.new(1.12, 0.9, 1.24),
				Offset = CFrame.new(0, -0.25, -0.06),
				Color = Color3.fromRGB(68, 46, 30),
				MeshType = Enum.MeshType.Sphere,
			})
		end
	end

	-- Ortak govde tunigi / zirh kaplamasi
	if torso then
		attachPart(folder, torso, {
			Name = "GovdeZirhi",
			Size = Vector3.new(2.22, 1.85, 1.28),
			Offset = CFrame.new(0, 0.05, 0),
			Color = race.Colors.Primary,
			MeshType = Enum.MeshType.Sphere,
		})
	end
	if lowerTorso then
		attachPart(folder, lowerTorso, {
			Name = "EtekTunigi",
			Size = Vector3.new(2.14, 0.9, 1.26),
			Offset = CFrame.new(0, -0.05, 0),
			Color = race.Colors.Accent,
			MeshType = Enum.MeshType.Sphere,
		})
	end

	if raceId == "Insan" then
		-- Kraliyet sovalye omuzluklari, altin serit, pelerin, tac
		for _, arm in ipairs({ leftArm, rightArm }) do
			if arm then
				attachPart(folder, arm, {
					Name = "YuvarlakOmuzluk",
					Size = Vector3.new(1.42, 0.88, 1.42),
					Offset = CFrame.new(0, 0.52, 0),
					Color = race.Colors.Metal,
					Material = Enum.Material.Metal,
					MeshType = Enum.MeshType.Sphere,
				})
				attachPart(folder, arm, {
					Name = "OmuzlukSerit",
					Size = Vector3.new(1.46, 0.24, 1.46),
					Offset = CFrame.new(0, 0.36, 0),
					Color = race.Colors.Accent,
					Material = Enum.Material.Metal,
					MeshType = Enum.MeshType.Cylinder,
				})
			end
		end
		if head then
			attachPart(folder, head, {
				Name = "SovalyeSac",
				Size = Vector3.new(1.36, 0.88, 1.38),
				Offset = CFrame.new(0, 0.34, 0.08),
				Color = Color3.fromRGB(92, 58, 34),
				MeshType = Enum.MeshType.Sphere,
			})
		end
		if torso then
			attachPart(folder, torso, {
				Name = "KraliyetPelerin",
				Size = Vector3.new(2.16, 3.05, 0.3),
				Offset = CFrame.new(0, -0.45, 0.72) * CFrame.Angles(math.rad(10), 0, 0),
				Color = race.Colors.Primary,
				MeshType = Enum.MeshType.Sphere,
			})
			attachPart(folder, torso, {
				Name = "KemerToka",
				Size = Vector3.new(0.72, 0.56, 0.36),
				Offset = CFrame.new(0, -0.75, -0.64),
				Color = race.Colors.Accent,
				Material = Enum.Material.Metal,
				MeshType = Enum.MeshType.Sphere,
			})
		end
	elseif raceId == "Ork" then
		-- Kavisli alt disler, dikenli yuvarlak omuzluk, omuz boynuzlari, savas kusagi
		if head then
			for _, sx in ipairs({ -0.32, 0.32 }) do
				attachPart(folder, head, {
					Name = "KavisliDis",
					Size = Vector3.new(0.24, 0.62, 0.24),
					Offset = CFrame.new(sx, -0.32, -0.62) * CFrame.Angles(math.rad(-26), 0, 0),
					Color = Color3.fromRGB(246, 238, 212),
					MeshType = Enum.MeshType.Sphere,
				})
			end
			attachPart(folder, head, {
				Name = "SavasBand",
				Size = Vector3.new(1.38, 0.28, 1.38),
				Offset = CFrame.new(0, 0.32, 0),
				Color = race.Colors.Primary,
				MeshType = Enum.MeshType.Cylinder,
			})
		end
		for _, arm in ipairs({ leftArm, rightArm }) do
			if arm then
				attachPart(folder, arm, {
					Name = "YuvarlakDikenliOmuzluk",
					Size = Vector3.new(1.58, 1.04, 1.58),
					Offset = CFrame.new(0, 0.54, 0),
					Color = race.Colors.Metal,
					Material = Enum.Material.Metal,
					MeshType = Enum.MeshType.Sphere,
				})
				attachPart(folder, arm, {
					Name = "OmuzBoynuz",
					Size = Vector3.new(0.32, 0.98, 0.32),
					Offset = CFrame.new(0, 1.18, 0) * CFrame.Angles(0, 0, math.rad(14)),
					Color = Color3.fromRGB(218, 208, 192),
					MeshType = Enum.MeshType.Sphere,
				})
			end
		end
		if torso then
			attachPart(folder, torso, {
				Name = "SavasKusagi",
				Size = Vector3.new(2.38, 0.56, 1.4),
				Offset = CFrame.new(0, -0.7, 0),
				Color = race.Colors.Accent,
				MeshType = Enum.MeshType.Sphere,
			})
		end
	elseif raceId == "Elf" then
		-- Konik kulaklar, altin tac, ipeksi sac, akici pelerin, parlayan mana kristali
		if head then
			attachPart(folder, head, {
				Name = "SolKulak",
				Size = Vector3.new(0.24, 0.32, 1.12),
				Offset = CFrame.new(-0.7, 0.12, 0.18) * CFrame.Angles(math.rad(22), math.rad(-28), 0),
				Color = race.Colors.Skin,
				MeshType = Enum.MeshType.Sphere,
			})
			attachPart(folder, head, {
				Name = "SagKulak",
				Size = Vector3.new(0.24, 0.32, 1.12),
				Offset = CFrame.new(0.7, 0.12, 0.18) * CFrame.Angles(math.rad(22), math.rad(28), 0),
				Color = race.Colors.Skin,
				MeshType = Enum.MeshType.Sphere,
			})
			attachPart(folder, head, {
				Name = "ElfSac",
				Size = Vector3.new(1.38, 1.05, 1.42),
				Offset = CFrame.new(0, 0.28, 0.14),
				Color = Color3.fromRGB(238, 214, 138),
				MeshType = Enum.MeshType.Sphere,
			})
			attachPart(folder, head, {
				Name = "ElfTac",
				Size = Vector3.new(1.42, 0.18, 1.42),
				Offset = CFrame.new(0, 0.36, 0),
				Color = race.Colors.Accent,
				Material = Enum.Material.Metal,
				MeshType = Enum.MeshType.Cylinder,
			})
		end
		if torso then
			attachPart(folder, torso, {
				Name = "ElfPelerin",
				Size = Vector3.new(1.94, 3.2, 0.28),
				Offset = CFrame.new(0, -0.5, 0.64) * CFrame.Angles(math.rad(12), 0, 0),
				Color = race.Colors.Primary,
				MeshType = Enum.MeshType.Sphere,
			})
			attachPart(folder, torso, {
				Name = "ManaKristali",
				Size = Vector3.new(0.62, 0.8, 0.62),
				Offset = CFrame.new(0, 0.35, -0.64),
				Color = Color3.fromRGB(118, 248, 198),
				Material = Enum.Material.Neon,
				MeshType = Enum.MeshType.Sphere,
			})
		end
	elseif raceId == "Cuce" then
		-- Orgulu sakal bukleleri, kubbeli bronz migfer, tepelik, agir dovme kemer
		if head then
			attachPart(folder, head, {
				Name = "SakalAna",
				Size = Vector3.new(1.28, 1.48, 0.74),
				Offset = CFrame.new(0, -0.62, -0.45),
				Color = Color3.fromRGB(142, 78, 34),
				MeshType = Enum.MeshType.Sphere,
			})
			for _, sx in ipairs({ -0.35, 0.35 }) do
				attachPart(folder, head, {
					Name = "SakalBukle",
					Size = Vector3.new(0.42, 0.86, 0.42),
					Offset = CFrame.new(sx, -1.2, -0.52),
					Color = Color3.fromRGB(128, 68, 28),
					MeshType = Enum.MeshType.Sphere,
				})
			end
			attachPart(folder, head, {
				Name = "MigferKubbe",
				Size = Vector3.new(1.44, 0.96, 1.44),
				Offset = CFrame.new(0, 0.46, 0),
				Color = race.Colors.Metal,
				Material = Enum.Material.Metal,
				MeshType = Enum.MeshType.Sphere,
			})
			attachPart(folder, head, {
				Name = "MigferTepelik",
				Size = Vector3.new(0.32, 0.64, 1.24),
				Offset = CFrame.new(0, 0.92, 0),
				Color = race.Colors.Accent,
				Material = Enum.Material.Metal,
				MeshType = Enum.MeshType.Sphere,
			})
		end
		if torso then
			attachPart(folder, torso, {
				Name = "DovmeKemer",
				Size = Vector3.new(2.3, 0.64, 1.4),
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

	local ageVal = player:GetAttribute("Age")
	local currentAge = if type(ageVal) == "number" then ageVal else GameConfig.GROWTH.StartingAge
	CharacterStyler.ApplyAgeScale(player, character, currentAge)
end

return CharacterStyler
