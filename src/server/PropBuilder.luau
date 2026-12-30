--!strict
-- PropBuilder.luau (v0.3)
-- Cok parcali stilize fantastik ortacag modelleri:
-- * Fener direkleri, sancak direkleri, tas kuyu, pazar tezgahlari, kasalar/ficilar, saman balyalari, citler
-- * Titreyen kamp atesleri (PointLight + ParticleEmitter)
-- * Parlayan dev Ember Mantarlari (kavisli govde, benekli katmanli sapka, spor parcaciklari)
-- * Cok katmanli Cam ve Mese agaclari (koklu, etkilesimli)
-- * Kemerli ahsap kopru + golet / sazliklar
-- * Dunya Bossu Harabe Arenasi (kirik sutunlar, akkor monolitler)
-- * Merkez Ele Gecirme Bayrak Aniti (tas platform, run halkasi, 4 koseli mangallar)
-- * 3 Cag Belediye Binasi prefab modelleri (Tas -> Demir -> Kale)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Blueprints = require(Shared:WaitForChild("Blueprints"))

local PropBuilder = {}

local nightLights: { PointLight } = {}

function PropBuilder.GetNightLights(): { PointLight }
	return nightLights
end

function PropBuilder.ClearNightLights()
	table.clear(nightLights)
end

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame?,
	Position: Vector3?,
	Color: Color3,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	CanCollide: boolean?,
	CastShadow: boolean?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Shape = props.Shape or Enum.PartType.Block
	p.Transparency = props.Transparency or 0
	p.Anchored = true
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.CastShadow = if props.CastShadow == nil then true else props.CastShadow
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function addWarmLight(parent: BasePart, color: Color3, range: number, brightness: number, registerNight: boolean?)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	if registerNight then
		table.insert(nightLights, l)
	end
	return l
end

function PropBuilder.CreateLanternPost(parent: Instance, pos: Vector3, rotDeg: number?)
	local m = Instance.new("Model")
	m.Name = "FenerDiregi"
	local baseCF = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotDeg or 0), 0)

	makePart({
		Name = "TasTaban",
		Size = Vector3.new(1.6, 1.0, 1.6),
		CFrame = baseCF * CFrame.new(0, 0.5, 0),
		Color = Color3.fromRGB(132, 128, 122),
		Material = Enum.Material.Slate,
		Parent = m,
	})
	makePart({
		Name = "Direk",
		Size = Vector3.new(0.6, 8.5, 0.6),
		CFrame = baseCF * CFrame.new(0, 5.0, 0),
		Color = Color3.fromRGB(98, 68, 42),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	makePart({
		Name = "Kol",
		Size = Vector3.new(0.5, 0.5, 2.4),
		CFrame = baseCF * CFrame.new(0, 8.8, 1.0),
		Color = Color3.fromRGB(98, 68, 42),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	local bulb = makePart({
		Name = "FenerIsik",
		Size = Vector3.new(1.25, 1.45, 1.25),
		CFrame = baseCF * CFrame.new(0, 7.8, 1.9),
		Color = Color3.fromRGB(255, 204, 96),
		Material = Enum.Material.Neon,
		Shape = Enum.PartType.Ball,
		CanCollide = false,
		CastShadow = false,
		Parent = m,
	})
	makePart({
		Name = "FenerSapka",
		Size = Vector3.new(1.5, 0.35, 1.5),
		CFrame = baseCF * CFrame.new(0, 8.6, 1.9),
		Color = Color3.fromRGB(64, 68, 74),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = m,
	})
	addWarmLight(bulb, Color3.fromRGB(255, 192, 88), 30, 2.0, true)
	m.Parent = parent
end

function PropBuilder.CreateBannerPole(parent: Instance, pos: Vector3, color: Color3, rotDeg: number?)
	local m = Instance.new("Model")
	m.Name = "SancakDiregi"
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotDeg or 0), 0)

	makePart({
		Name = "Taban",
		Size = Vector3.new(1.4, 0.8, 1.4),
		CFrame = cf * CFrame.new(0, 0.4, 0),
		Color = Color3.fromRGB(132, 128, 122),
		Material = Enum.Material.Slate,
		Parent = m,
	})
	makePart({
		Name = "Direk",
		Size = Vector3.new(0.55, 13, 0.55),
		CFrame = cf * CFrame.new(0, 6.8, 0),
		Color = Color3.fromRGB(108, 74, 44),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	makePart({
		Name = "UstBaslik",
		Size = Vector3.new(0.95, 0.95, 0.95),
		CFrame = cf * CFrame.new(0, 13.5, 0),
		Color = Color3.fromRGB(224, 178, 72),
		Material = Enum.Material.Metal,
		Shape = Enum.PartType.Ball,
		Parent = m,
	})
	makePart({
		Name = "Sancak",
		Size = Vector3.new(0.25, 5.2, 2.8),
		CFrame = cf * CFrame.new(0, 9.6, 1.6),
		Color = color,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = m,
	})
	m.Parent = parent
end

function PropBuilder.CreateStoneWell(parent: Instance, pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "TasKuyu"
	for i = 0, 7 do
		local ang = math.rad(i * 45)
		makePart({
			Name = "Duvar",
			Size = Vector3.new(2.2, 2.6, 1.2),
			CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * 3.1, 1.3, math.sin(ang) * 3.1)) * CFrame.Angles(0, -ang + math.pi / 2, 0),
			Color = if i % 2 == 0 then Color3.fromRGB(142, 138, 132) else Color3.fromRGB(128, 124, 118),
			Material = Enum.Material.Slate,
			Parent = m,
		})
	end
	makePart({
		Name = "Su",
		Size = Vector3.new(5.2, 0.6, 5.2),
		Position = pos + Vector3.new(0, 1.4, 0),
		Color = Color3.fromRGB(68, 152, 178),
		Material = Enum.Material.SmoothPlastic,
		Shape = Enum.PartType.Cylinder,
		CanCollide = false,
		Parent = m,
	})
	for _, sx in ipairs({ -1, 1 }) do
		makePart({
			Name = "Sutun",
			Size = Vector3.new(0.7, 6.2, 0.7),
			Position = pos + Vector3.new(sx * 3.2, 4.6, 0),
			Color = Color3.fromRGB(112, 78, 48),
			Material = Enum.Material.WoodPlanks,
			Parent = m,
		})
	end
	makePart({
		Name = "CatiSol",
		Size = Vector3.new(8.2, 0.6, 3.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 8.2, -1.3)) * CFrame.Angles(math.rad(28), 0, 0),
		Color = Color3.fromRGB(148, 72, 52),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	makePart({
		Name = "CatiSag",
		Size = Vector3.new(8.2, 0.6, 3.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 8.2, 1.3)) * CFrame.Angles(math.rad(-28), 0, 0),
		Color = Color3.fromRGB(148, 72, 52),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	m.Parent = parent
end

function PropBuilder.CreateMarketStall(parent: Instance, pos: Vector3, rotDeg: number, awningColor: Color3)
	local m = Instance.new("Model")
	m.Name = "PazarTezgahi"
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotDeg), 0)

	makePart({
		Name = "Tezgah",
		Size = Vector3.new(9.5, 2.8, 4.2),
		CFrame = cf * CFrame.new(0, 1.4, 0),
		Color = Color3.fromRGB(132, 92, 56),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	for _, sx in ipairs({ -4.2, 4.2 }) do
		for _, sz in ipairs({ -1.8, 1.8 }) do
			makePart({
				Name = "Direk",
				Size = Vector3.new(0.55, 7.2, 0.55),
				CFrame = cf * CFrame.new(sx, 3.6, sz),
				Color = Color3.fromRGB(102, 68, 42),
				Material = Enum.Material.WoodPlanks,
				Parent = m,
			})
		end
	end
	makePart({
		Name = "Tente1",
		Size = Vector3.new(10.6, 0.45, 5.4),
		CFrame = cf * CFrame.new(0, 7.4, 0.3) * CFrame.Angles(math.rad(14), 0, 0),
		Color = awningColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = m,
	})
	makePart({
		Name = "TenteSerit",
		Size = Vector3.new(10.65, 0.5, 1.2),
		CFrame = cf * CFrame.new(0, 6.75, 2.65) * CFrame.Angles(math.rad(14), 0, 0),
		Color = Color3.fromRGB(242, 228, 196),
		Material = Enum.Material.SmoothPlastic,
		Parent = m,
	})
	-- Tezgah ustu mallar
	makePart({
		Name = "Sandik",
		Size = Vector3.new(1.8, 1.1, 1.4),
		CFrame = cf * CFrame.new(-2.4, 3.35, 0.2),
		Color = Color3.fromRGB(172, 128, 72),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	makePart({
		Name = "MantarSepeti",
		Size = Vector3.new(1.3, 1.0, 1.3),
		CFrame = cf * CFrame.new(1.8, 3.3, 0.1),
		Color = Color3.fromRGB(244, 138, 64),
		Material = Enum.Material.Neon,
		Shape = Enum.PartType.Ball,
		Parent = m,
	})
	m.Parent = parent
end

function PropBuilder.CreateCrateAndBarrelCluster(parent: Instance, pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "KasaVeFici"
	makePart({
		Name = "Kasa1",
		Size = Vector3.new(2.6, 2.6, 2.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, math.rad(18), 0),
		Color = Color3.fromRGB(152, 108, 64),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	makePart({
		Name = "Kasa2",
		Size = Vector3.new(2.0, 2.0, 2.0),
		CFrame = CFrame.new(pos + Vector3.new(0.2, 3.6, -0.1)) * CFrame.Angles(0, math.rad(-24), 0),
		Color = Color3.fromRGB(138, 96, 56),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	makePart({
		Name = "Fici",
		Size = Vector3.new(3.0, 2.2, 2.2),
		CFrame = CFrame.new(pos + Vector3.new(2.8, 1.5, 0.8)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(122, 82, 48),
		Material = Enum.Material.WoodPlanks,
		Shape = Enum.PartType.Cylinder,
		Parent = m,
	})
	m.Parent = parent
end

function PropBuilder.CreateFenceSegment(parent: Instance, pos: Vector3, length: number, rotDeg: number)
	local m = Instance.new("Model")
	m.Name = "Cit"
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(rotDeg), 0)
	local half = length / 2
	for _, sx in ipairs({ -half, half }) do
		makePart({
			Name = "CitDirek",
			Size = Vector3.new(0.6, 3.4, 0.6),
			CFrame = cf * CFrame.new(sx, 1.7, 0),
			Color = Color3.fromRGB(112, 78, 48),
			Material = Enum.Material.WoodPlanks,
			Parent = m,
		})
	end
	makePart({
		Name = "UstKiris",
		Size = Vector3.new(length + 0.4, 0.45, 0.35),
		CFrame = cf * CFrame.new(0, 2.6, 0),
		Color = Color3.fromRGB(128, 92, 58),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	makePart({
		Name = "AltKiris",
		Size = Vector3.new(length + 0.4, 0.45, 0.35),
		CFrame = cf * CFrame.new(0, 1.3, 0),
		Color = Color3.fromRGB(128, 92, 58),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	m.Parent = parent
end

function PropBuilder.CreateHayBale(parent: Instance, pos: Vector3, rotDeg: number?)
	makePart({
		Name = "SamanBalyasi",
		Size = Vector3.new(3.8, 2.4, 2.4),
		CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, math.rad(rotDeg or 0), 0),
		Color = Color3.fromRGB(218, 184, 92),
		Material = Enum.Material.Grass,
		Parent = parent,
	})
end

function PropBuilder.CreateCampfire(parent: Instance, pos: Vector3)
	local model = Instance.new("Model")
	model.Name = "KampAtesi"
	for i = 0, 7 do
		local ang = math.rad(i * 45)
		makePart({
			Name = "Tas",
			Size = Vector3.new(1.5, 1.0, 1.5),
			CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * 2.9, 0.5, math.sin(ang) * 2.9)) * CFrame.Angles(0, ang, 0),
			Color = if i % 2 == 0 then Color3.fromRGB(126, 122, 118) else Color3.fromRGB(108, 106, 104),
			Material = Enum.Material.Slate,
			Parent = model,
		})
	end
	for i = 0, 2 do
		makePart({
			Name = "Odun",
			Size = Vector3.new(4.2, 0.7, 0.7),
			CFrame = CFrame.new(pos + Vector3.new(0, 0.65, 0)) * CFrame.Angles(0, math.rad(i * 60), math.rad(14)),
			Color = Color3.fromRGB(92, 62, 38),
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
	end
	local flame = makePart({
		Name = "Alev",
		Size = Vector3.new(2.0, 2.8, 2.0),
		Position = pos + Vector3.new(0, 1.6, 0),
		Color = Color3.fromRGB(255, 148, 42),
		Material = Enum.Material.Neon,
		CanCollide = false,
		CastShadow = false,
		Parent = model,
	})
	addWarmLight(flame, Color3.fromRGB(255, 162, 68), 34, 2.6, true)

	local embers = Instance.new("ParticleEmitter")
	embers.Color = ColorSequence.new(Color3.fromRGB(255, 214, 96), Color3.fromRGB(238, 92, 32))
	embers.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.05) })
	embers.Lifetime = NumberRange.new(0.8, 1.8)
	embers.Rate = 24
	embers.Speed = NumberRange.new(3, 6)
	embers.SpreadAngle = Vector2.new(24, 24)
	embers.LightEmission = 1
	embers.Parent = flame

	model.Parent = parent
end

function PropBuilder.CreatePondAndBridge(parent: Instance, center: Vector3)
	local m = Instance.new("Model")
	m.Name = "GoletVeKopru"

	makePart({
		Name = "SuYuzeyi",
		Size = Vector3.new(2, 54, 42),
		CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(64, 158, 186),
		Material = Enum.Material.SmoothPlastic,
		Shape = Enum.PartType.Cylinder,
		Transparency = 0.25,
		CanCollide = false,
		Parent = m,
	})

	-- Kemerli ahsap kopru
	local numPlanks = 11
	for i = 1, numPlanks do
		local t = (i - 1) / (numPlanks - 1) - 0.5 -- -0.5..0.5
		local xOff = t * 34
		local archY = math.cos(t * math.pi) * 3.4 + 1.8
		local tilt = -math.sin(t * math.pi) * 0.26
		makePart({
			Name = "KopruTahta",
			Size = Vector3.new(3.1, 0.65, 9.2),
			CFrame = CFrame.new(center + Vector3.new(xOff, archY, 0)) * CFrame.Angles(0, 0, tilt),
			Color = Color3.fromRGB(132, 92, 56),
			Material = Enum.Material.WoodPlanks,
			Parent = m,
		})
		if i % 2 == 1 then
			for _, sz in ipairs({ -4.2, 4.2 }) do
				makePart({
					Name = "KopruDikme",
					Size = Vector3.new(0.55, 2.8, 0.55),
					CFrame = CFrame.new(center + Vector3.new(xOff, archY + 1.5, sz)),
					Color = Color3.fromRGB(98, 68, 42),
					Material = Enum.Material.WoodPlanks,
					Parent = m,
				})
			end
		end
	end

	-- Kiyida sazliklar ve kayalar
	for i = 1, 10 do
		local ang = math.rad(i * 36)
		local rPos = center + Vector3.new(math.cos(ang) * 23, 1.4, math.sin(ang) * 21)
		makePart({
			Name = "KiyiTasi",
			Size = Vector3.new(3.4, 2.1, 2.8),
			CFrame = CFrame.new(rPos) * CFrame.Angles(0, ang, 0),
			Color = Color3.fromRGB(136, 138, 142),
			Material = Enum.Material.Slate,
			Parent = m,
		})
	end
	m.Parent = parent
end

function PropBuilder.CreateGiantMushroom(parent: Instance, pos: Vector3, scale: number, capColor: Color3)
	local model = Instance.new("Model")
	model.Name = "ParlayanMantar"

	-- Kavisli 3 parcali govde
	makePart({
		Name = "GovdeAlt",
		Size = Vector3.new(2.8 * scale, 4.2 * scale, 2.8 * scale),
		CFrame = CFrame.new(pos + Vector3.new(0, 2.1 * scale, 0)) * CFrame.Angles(math.rad(6), 0, 0),
		Color = Color3.fromRGB(232, 214, 182),
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	makePart({
		Name = "GovdeOrta",
		Size = Vector3.new(2.2 * scale, 4.4 * scale, 2.2 * scale),
		CFrame = CFrame.new(pos + Vector3.new(0.2 * scale, 5.8 * scale, 0.3 * scale)) * CFrame.Angles(math.rad(-8), 0, math.rad(4)),
		Color = Color3.fromRGB(238, 224, 196),
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	makePart({
		Name = "GovdeUst",
		Size = Vector3.new(1.8 * scale, 3.2 * scale, 1.8 * scale),
		CFrame = CFrame.new(pos + Vector3.new(0.1 * scale, 9.0 * scale, 0.1 * scale)),
		Color = Color3.fromRGB(246, 232, 206),
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})

	-- Katmanli parlayan benekli sapka
	local cap = makePart({
		Name = "Sapka",
		Size = Vector3.new(11.5 * scale, 3.6 * scale, 11.5 * scale),
		Position = pos + Vector3.new(0.1 * scale, 11.2 * scale, 0.1 * scale),
		Color = capColor,
		Material = Enum.Material.Neon,
		Shape = Enum.PartType.Ball,
		Parent = model,
	})
	makePart({
		Name = "SapkaTepesi",
		Size = Vector3.new(7.2 * scale, 2.4 * scale, 7.2 * scale),
		Position = pos + Vector3.new(0.1 * scale, 12.6 * scale, 0.1 * scale),
		Color = capColor,
		Material = Enum.Material.SmoothPlastic,
		Shape = Enum.PartType.Ball,
		CanCollide = false,
		Parent = model,
	})
	-- Benekler
	for i = 1, 5 do
		local ang = math.rad(i * 72)
		makePart({
			Name = "Benek",
			Size = Vector3.new(1.5 * scale, 0.65 * scale, 1.5 * scale),
			Position = cap.Position + Vector3.new(math.cos(ang) * 3.6 * scale, 1.2 * scale, math.sin(ang) * 3.6 * scale),
			Color = Color3.fromRGB(255, 244, 218),
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			CanCollide = false,
			CastShadow = false,
			Parent = model,
		})
	end

	addWarmLight(cap, capColor, 28 * scale, 1.9, true)

	local spores = Instance.new("ParticleEmitter")
	spores.Color = ColorSequence.new(capColor, Color3.fromRGB(255, 238, 178))
	spores.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.08) })
	spores.Lifetime = NumberRange.new(2.2, 4.0)
	spores.Rate = 10
	spores.Speed = NumberRange.new(1.0, 2.4)
	spores.SpreadAngle = Vector2.new(35, 35)
	spores.LightEmission = 1
	spores.Parent = cap

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Mantar Topla"
	prompt.ObjectText = "Parlayan Mantar"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 15
	prompt.Parent = cap

	model.PrimaryPart = cap
	model.Parent = parent
end

function PropBuilder.CreateStylizedTree(parent: Instance, pos: Vector3, scale: number, isPine: boolean)
	local model = Instance.new("Model")
	model.Name = "Agac"

	local trunk = makePart({
		Name = "Govde",
		Size = Vector3.new(2.0 * scale, 9.5 * scale, 2.0 * scale),
		Position = pos + Vector3.new(0, 4.75 * scale, 0),
		Color = Color3.fromRGB(112, 78, 48),
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	-- Kokler
	for i = 0, 3 do
		local ang = math.rad(i * 90 + 25)
		makePart({
			Name = "Kok",
			Size = Vector3.new(1.2 * scale, 1.8 * scale, 2.6 * scale),
			CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * 1.4 * scale, 0.6 * scale, math.sin(ang) * 1.4 * scale)) * CFrame.Angles(math.rad(25), ang, 0),
			Color = Color3.fromRGB(98, 68, 42),
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
	end

	if isPine then
		local layers = {
			{ Y = 8.0, S = 10.5, H = 4.2, C = Color3.fromRGB(48, 108, 62) },
			{ Y = 11.4, S = 8.0, H = 3.8, C = Color3.fromRGB(58, 126, 68) },
			{ Y = 14.4, S = 5.4, H = 3.6, C = Color3.fromRGB(72, 142, 76) },
		}
		for _, l in ipairs(layers) do
			makePart({
				Name = "CamKatman",
				Size = Vector3.new(l.S * scale, l.H * scale, l.S * scale),
				Position = pos + Vector3.new(0, l.Y * scale, 0),
				Color = l.C,
				Material = Enum.Material.SmoothPlastic,
				Parent = model,
			})
		end
	else
		makePart({
			Name = "YaprakAna",
			Size = Vector3.new(10 * scale, 6 * scale, 10 * scale),
			Position = pos + Vector3.new(0, 10.2 * scale, 0),
			Color = Color3.fromRGB(76, 138, 64),
			Material = Enum.Material.SmoothPlastic,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		makePart({
			Name = "YaprakUst",
			Size = Vector3.new(7.4 * scale, 5.2 * scale, 7.4 * scale),
			Position = pos + Vector3.new(1.4 * scale, 13.0 * scale, -0.8 * scale),
			Color = Color3.fromRGB(102, 162, 74),
			Material = Enum.Material.SmoothPlastic,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Odun Kes"
	prompt.ObjectText = "Meşe Ağacı"
	prompt.HoldDuration = 0.7
	prompt.MaxActivationDistance = 12
	prompt.Parent = trunk

	model.PrimaryPart = trunk
	model.Parent = parent
end

function PropBuilder.CreateBossArena(parent: Instance, center: Vector3)
	local m = Instance.new("Model")
	m.Name = "DunyaBossuArenasi"

	makePart({
		Name = "ArenaTaban",
		Size = Vector3.new(1.4, 72, 72),
		CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(118, 114, 112),
		Material = Enum.Material.Slate,
		Shape = Enum.PartType.Cylinder,
		Parent = m,
	})
	makePart({
		Name = "RunHalkasi",
		Size = Vector3.new(0.25, 36, 36),
		CFrame = CFrame.new(center + Vector3.new(0, 0.75, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(238, 108, 42),
		Material = Enum.Material.Neon,
		Shape = Enum.PartType.Cylinder,
		Transparency = 0.35,
		CanCollide = false,
		Parent = m,
	})
	for i = 0, 7 do
		local ang = math.rad(i * 45)
		local pPos = center + Vector3.new(math.cos(ang) * 31, 0, math.sin(ang) * 31)
		local height = if i % 2 == 0 then 16 else 9
		makePart({
			Name = "HarabeSutun",
			Size = Vector3.new(3.6, height, 3.6),
			CFrame = CFrame.new(pPos + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, -ang, 0),
			Color = Color3.fromRGB(132, 128, 122),
			Material = Enum.Material.Slate,
			Parent = m,
		})
		if i % 2 == 0 then
			local gem = makePart({
				Name = "AkkorMonolit",
				Size = Vector3.new(2.0, 3.2, 2.0),
				CFrame = CFrame.new(pPos + Vector3.new(0, height + 2.0, 0)) * CFrame.Angles(math.rad(15), ang, math.rad(15)),
				Color = Color3.fromRGB(255, 118, 44),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = m,
			})
			addWarmLight(gem, Color3.fromRGB(255, 128, 48), 28, 2.2, true)
		end
	end
	m.Parent = parent
end

function PropBuilder.CreateCaptureMonument(parent: Instance, flagPos: Vector3): BasePart
	local m = Instance.new("Model")
	m.Name = "MerkezBayrakAniti"

	makePart({
		Name = "BayrakPlatformuAlt",
		Size = Vector3.new(1.4, 46, 46),
		CFrame = CFrame.new(flagPos - Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(142, 134, 122),
		Material = Enum.Material.Slate,
		Shape = Enum.PartType.Cylinder,
		Parent = m,
	})
	makePart({
		Name = "BayrakPlatformuUst",
		Size = Vector3.new(1.2, 24, 24),
		CFrame = CFrame.new(flagPos + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(172, 162, 146),
		Material = Enum.Material.Slate,
		Shape = Enum.PartType.Cylinder,
		Parent = m,
	})
	makePart({
		Name = "BayrakRun",
		Size = Vector3.new(0.25, 18, 18),
		CFrame = CFrame.new(flagPos + Vector3.new(0, 1.35, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 198, 86),
		Material = Enum.Material.Neon,
		Shape = Enum.PartType.Cylinder,
		Transparency = 0.28,
		CanCollide = false,
		Parent = m,
	})
	makePart({
		Name = "BayrakDiregi",
		Size = Vector3.new(1.3, 28, 1.3),
		Position = flagPos + Vector3.new(0, 14.5, 0),
		Color = Color3.fromRGB(98, 74, 48),
		Material = Enum.Material.WoodPlanks,
		Parent = m,
	})
	local banner = makePart({
		Name = "MerkezBayrak",
		Size = Vector3.new(11, 5.5, 0.55),
		Position = flagPos + Vector3.new(5.8, 24.5, 0),
		Color = Color3.fromRGB(238, 198, 92),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = m,
	})

	-- 4 koseli ates mangali
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local bPos = flagPos + Vector3.new(sx * 15, 0, sz * 15)
			makePart({
				Name = "MangalSutun",
				Size = Vector3.new(2.2, 4.2, 2.2),
				Position = bPos + Vector3.new(0, 2.1, 0),
				Color = Color3.fromRGB(112, 110, 106),
				Material = Enum.Material.Slate,
				Parent = m,
			})
			local fire = makePart({
				Name = "MangalAtesi",
				Size = Vector3.new(1.6, 2.0, 1.6),
				Position = bPos + Vector3.new(0, 5.0, 0),
				Color = Color3.fromRGB(255, 148, 42),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = m,
			})
			addWarmLight(fire, Color3.fromRGB(255, 168, 72), 26, 2.2, true)
		end
	end

	m.Parent = parent
	return banner
end

function PropBuilder.BuildTownHallPrefab(parent: Instance, era: number, cframe: CFrame, clanId: string, clanColor: Color3): Model
	local bpId = "BelediyeBinasi_Tas"
	if era == 2 then
		bpId = "BelediyeBinasi_Demir"
	elseif era >= 3 then
		bpId = "BelediyeBinasi_Kale"
	end
	local bp = Blueprints[bpId]

	local model = Instance.new("Model")
	model.Name = bpId
	model:SetAttribute("ClanId", clanId)
	model:SetAttribute("BlueprintId", bpId)
	model:SetAttribute("MaxHealth", bp.MaxHealth)
	model:SetAttribute("Health", bp.MaxHealth)
	model:SetAttribute("BuildProgress", 100)
	model:SetAttribute("IsTownHall", true)

	local base = makePart({
		Name = "Base",
		Size = bp.Size,
		Position = cframe.Position + Vector3.new(0, bp.Size.Y / 2, 0),
		Color = bp.Color,
		Material = bp.Material,
		Parent = model,
	})

	-- Giris kemeri & ahsap kapi
	makePart({
		Name = "KapiCercese",
		Size = Vector3.new(7.4, 8.2, 2.0),
		Position = base.Position + Vector3.new(0, -bp.Size.Y / 2 + 4.1, bp.Size.Z / 2 + 0.4),
		Color = Color3.fromRGB(108, 108, 112),
		Material = Enum.Material.Slate,
		Parent = model,
	})
	makePart({
		Name = "Kapi",
		Size = Vector3.new(5.2, 6.6, 0.8),
		Position = base.Position + Vector3.new(0, -bp.Size.Y / 2 + 3.3, bp.Size.Z / 2 + 1.1),
		Color = Color3.fromRGB(96, 62, 36),
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	-- Giris mesaleleri
	for _, sx in ipairs({ -4.8, 4.8 }) do
		local t = makePart({
			Name = "Mesale",
			Size = Vector3.new(0.8, 1.4, 0.8),
			Position = base.Position + Vector3.new(sx, -bp.Size.Y / 2 + 6.0, bp.Size.Z / 2 + 1.4),
			Color = Color3.fromRGB(255, 162, 52),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = model,
		})
		addWarmLight(t, Color3.fromRGB(255, 168, 72), 20, 1.8, true)
	end

	-- Egimli cati
	makePart({
		Name = "CatiSol",
		Size = Vector3.new(bp.Size.X + 2.4, 1.8, bp.Size.Z * 0.66),
		CFrame = CFrame.new(base.Position + Vector3.new(0, bp.Size.Y / 2 + 2.6, -bp.Size.Z * 0.24)) * CFrame.Angles(math.rad(24), 0, 0),
		Color = bp.AccentColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	makePart({
		Name = "CatiSag",
		Size = Vector3.new(bp.Size.X + 2.4, 1.8, bp.Size.Z * 0.66),
		CFrame = CFrame.new(base.Position + Vector3.new(0, bp.Size.Y / 2 + 2.6, bp.Size.Z * 0.24)) * CFrame.Angles(math.rad(-24), 0, 0),
		Color = bp.AccentColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})

	-- Klan sancagi
	makePart({
		Name = "SancakDiregi",
		Size = Vector3.new(0.85, 13, 0.85),
		Position = base.Position + Vector3.new(0, bp.Size.Y / 2 + 10.5, 0),
		Color = Color3.fromRGB(92, 68, 44),
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	makePart({
		Name = "KlanSancagi",
		Size = Vector3.new(5.5, 3.4, 0.4),
		Position = base.Position + Vector3.new(2.9, bp.Size.Y / 2 + 14.5, 0),
		Color = clanColor,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = model,
	})

	-- Mazgallar (Demir & Kale)
	if era >= 2 then
		for _, sx in ipairs({ -1, 1 }) do
			for i = -1, 1 do
				makePart({
					Name = "Mazgal",
					Size = Vector3.new(2.2, 2.2, 2.2),
					Position = base.Position + Vector3.new(sx * (bp.Size.X / 2 - 0.6), bp.Size.Y / 2 + 1.1, i * (bp.Size.Z / 3)),
					Color = bp.Color,
					Material = Enum.Material.Slate,
					Parent = model,
				})
			end
		end
	end

	-- Kose burclari (Kale)
	if era >= 3 then
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				makePart({
					Name = "Burc",
					Size = Vector3.new(5.6, bp.Size.Y + 8, 5.6),
					Position = base.Position + Vector3.new(sx * (bp.Size.X / 2 - 0.8), 4, sz * (bp.Size.Z / 2 - 0.8)),
					Color = bp.Color,
					Material = Enum.Material.Slate,
					Parent = model,
				})
				makePart({
					Name = "BurcTaci",
					Size = Vector3.new(6.8, 1.4, 6.8),
					Position = base.Position + Vector3.new(sx * (bp.Size.X / 2 - 0.8), bp.Size.Y / 2 + 8.6, sz * (bp.Size.Z / 2 - 0.8)),
					Color = bp.AccentColor,
					Material = Enum.Material.Metal,
					Parent = model,
				})
			end
		end
	end

	model.PrimaryPart = base
	model:PivotTo(CFrame.new(cframe.Position + Vector3.new(0, bp.Size.Y / 2, 0)))
	model.Parent = parent
	return model
end

return PropBuilder
