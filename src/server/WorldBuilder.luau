--!strict
-- WorldBuilder.luau (v0.3)
-- Zengin cok katmanli stilize ortacag adasi:
-- * Cobblestone merkez meydan + SpawnLocation (pazar tezgahlari, kuyu, fenerler, kamp atesleri, citler)
-- * Kemerli ahsap koprulu golet, Dunya Bossu Harabe Arenasi, Merkez Bayrak Aniti
-- * Parlayan dev Ember Mantarlari, cok katmanli Cam & Mese agaclari
-- * v0.3 Atmosphere, ColorCorrectionEffect, BloomEffect, SunRaysEffect, DepthOfField + gece/gun batimi isik dengesi!

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local PropBuilder = require(script.Parent:WaitForChild("PropBuilder"))

local WorldBuilder = {}

local worldFolder: Folder
local builtFolder: Folder
local flagBannerPart: BasePart? = nil
local flagOwnerClanId: string? = nil
local flagCaptureProgress = 0
local capturingClanId: string? = nil

local function setupAtmosphere()
	Lighting.ClockTime = GameConfig.WORLD.StartClockTime
	Lighting.Brightness = 2.75
	Lighting.Ambient = Color3.fromRGB(104, 86, 68)
	Lighting.OutdoorAmbient = Color3.fromRGB(158, 134, 108)
	Lighting.EnvironmentDiffuseScale = 0.65
	Lighting.EnvironmentSpecularScale = 0.45
	Lighting.GlobalShadows = true
	Lighting.FogColor = Color3.fromRGB(232, 198, 158)
	Lighting.FogStart = 220
	Lighting.FogEnd = 1120

	for _, name in ipairs({ "EmberAtmosphere", "EmberColorCorrection", "EmberBloom", "EmberSunRays", "EmberDepthOfField" }) do
		local old = Lighting:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	local atmo = Instance.new("Atmosphere")
	atmo.Name = "EmberAtmosphere"
	atmo.Density = 0.3
	atmo.Offset = 0.14
	atmo.Color = Color3.fromRGB(238, 204, 166)
	atmo.Decay = Color3.fromRGB(168, 118, 82)
	atmo.Glare = 0.24
	atmo.Haze = 1.65
	atmo.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "EmberColorCorrection"
	cc.Brightness = 0.05
	cc.Contrast = 0.12
	cc.Saturation = 0.2
	cc.TintColor = Color3.fromRGB(255, 240, 218)
	cc.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "EmberBloom"
	bloom.Intensity = 0.52
	bloom.Size = 22
	bloom.Threshold = 1.0
	bloom.Parent = Lighting

	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Name = "EmberSunRays"
	sunRays.Intensity = 0.18
	sunRays.Spread = 0.8
	sunRays.Parent = Lighting

	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "EmberDepthOfField"
	dof.FarIntensity = 0.16
	dof.FocusDistance = 68
	dof.InFocusRadius = 90
	dof.NearIntensity = 0
	dof.Parent = Lighting
end

local function makePart(props: {
	Name: string,
	Size: Vector3,
	Position: Vector3,
	Color: Color3,
	Material: Enum.Material?,
	Transparency: number?,
	CanCollide: boolean?,
	Shape: Enum.PartType?,
	Orientation: Vector3?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.Position = props.Position
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Transparency = props.Transparency or 0
	p.Shape = props.Shape or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.Orientation then
		p.Orientation = props.Orientation
	end
	p.Parent = props.Parent
	return p
end

local function createRock(parent: Instance, pos: Vector3, scale: number, hasIron: boolean)
	local rock = makePart({
		Name = if hasIron then "DemirKayasi" else "TasKayasi",
		Size = Vector3.new(6.4 * scale, 4.6 * scale, 5.8 * scale),
		Position = pos + Vector3.new(0, 2.0 * scale, 0),
		Color = if hasIron then Color3.fromRGB(108, 122, 138) else Color3.fromRGB(138, 140, 144),
		Material = Enum.Material.Slate,
		Orientation = Vector3.new(0, math.random(0, 360), 0),
		Parent = parent,
	})
	if hasIron then
		makePart({
			Name = "DemirDamari",
			Size = Vector3.new(2.2 * scale, 2.2 * scale, 2.2 * scale),
			Position = pos + Vector3.new(1.2 * scale, 3.6 * scale, 0.5 * scale),
			Color = Color3.fromRGB(186, 204, 224),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = parent,
		})
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = if hasIron then "Demir Kaz" else "Taş Kaz"
	prompt.ObjectText = if hasIron then "Demir Damarı" else "Kaya"
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 12
	prompt.Parent = rock
end

function WorldBuilder.BuildTownHallPrefab(era: number, cframe: CFrame, clanId: string, clanColor: Color3): Model
	return PropBuilder.BuildTownHallPrefab(builtFolder, era, cframe, clanId, clanColor)
end

function WorldBuilder.GetBuiltFolder(): Folder
	return builtFolder
end

function WorldBuilder.Build()
	setupAtmosphere()
	PropBuilder.ClearNightLights()

	local existing = Workspace:FindFirstChild("EmberShroomWorld")
	if existing then
		existing:Destroy()
	end
	worldFolder = Instance.new("Folder")
	worldFolder.Name = "EmberShroomWorld"
	worldFolder.Parent = Workspace

	local existingBuilt = Workspace:FindFirstChild("BuiltStructures")
	if existingBuilt then
		existingBuilt:Destroy()
	end
	builtFolder = Instance.new("Folder")
	builtFolder.Name = "BuiltStructures"
	builtFolder.Parent = Workspace

	-- Okyanus
	makePart({
		Name = "Su",
		Size = Vector3.new(1400, 4, 1400),
		Position = Vector3.new(0, -1, 0),
		Color = Color3.fromRGB(48, 126, 162),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.2,
		CanCollide = false,
		Parent = worldFolder,
	})

	-- Ana ada zemini & kumsal kenar
	local r = GameConfig.WORLD.IslandRadius
	makePart({
		Name = "KumsalTaban",
		Size = Vector3.new(r * 2 + 28, 6, r * 2 + 28),
		Position = Vector3.new(0, 1.0, 0),
		Color = Color3.fromRGB(224, 198, 144),
		Material = Enum.Material.Sand,
		Parent = worldFolder,
	})
	makePart({
		Name = "AdaZemini",
		Size = Vector3.new(r * 2, 8, r * 2),
		Position = Vector3.new(0, 2, 0),
		Color = Color3.fromRGB(96, 152, 72),
		Material = Enum.Material.Grass,
		Parent = worldFolder,
	})

	-- Cok katmanli tepeler
	local hills = {
		{ Pos = Vector3.new(-150, 7, -45), Size = Vector3.new(105, 16, 105) },
		{ Pos = Vector3.new(152, 7, -38), Size = Vector3.new(102, 14, 98) },
		{ Pos = Vector3.new(-140, 8, 130), Size = Vector3.new(112, 18, 104) },
		{ Pos = Vector3.new(142, 7, 126), Size = Vector3.new(108, 15, 102) },
	}
	for i, h in ipairs(hills) do
		makePart({
			Name = "Tepe_" .. tostring(i),
			Size = h.Size,
			Position = h.Pos,
			Color = Color3.fromRGB(84, 138, 64),
			Material = Enum.Material.Grass,
			Parent = worldFolder,
		})
	end

	-- Merkez Cobblestone Guvenli Bolge Meydani + SpawnLocation
	local szPos = GameConfig.WORLD.SafeZoneCenter
	makePart({
		Name = "SafeZonePlatform",
		Size = Vector3.new(GameConfig.WORLD.SafeZoneRadius * 2, 1.4, GameConfig.WORLD.SafeZoneRadius * 2),
		Position = szPos - Vector3.new(0, 0.2, 0),
		Color = Color3.fromRGB(168, 158, 142),
		Material = Enum.Material.Cobblestone,
		Parent = worldFolder,
	})
	-- Bayrak anitina uzanan tas yol
	makePart({
		Name = "AnaYol",
		Size = Vector3.new(14, 0.9, 120),
		Position = Vector3.new(0, 5.85, -62),
		Color = Color3.fromRGB(174, 164, 146),
		Material = Enum.Material.Cobblestone,
		Parent = worldFolder,
	})

	-- Spawn etrafinda parlayan sicak altin halka
	makePart({
		Name = "SpawnRunHalkasi",
		Size = Vector3.new(0.2, 22, 22),
		Position = szPos + Vector3.new(0, 0.56, 0),
		Orientation = Vector3.new(0, 0, 90),
		Color = Color3.fromRGB(246, 198, 92),
		Material = Enum.Material.Neon,
		Shape = Enum.PartType.Cylinder,
		Transparency = 0.45,
		CanCollide = false,
		Parent = worldFolder,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SafeZoneSpawn"
	spawn.Size = Vector3.new(14, 1.2, 14)
	spawn.Position = szPos + Vector3.new(0, 0.6, 0)
	spawn.Anchored = true
	spawn.Enabled = true
	spawn.Neutral = true
	spawn.CanCollide = true
	spawn.Color = Color3.fromRGB(224, 198, 142)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = worldFolder

	-- Meydan detaylari: kuyu, kamp atesi, pazar tezgahlari, fenerler, sancaklar, kasalar, saman balyalari, citler
	PropBuilder.CreateStoneWell(worldFolder, szPos + Vector3.new(-16, 0.5, -14))
	PropBuilder.CreateCampfire(worldFolder, szPos + Vector3.new(0, 0.5, 16))
	PropBuilder.CreateMarketStall(worldFolder, szPos + Vector3.new(-28, 0.5, 6), 90, Color3.fromRGB(186, 68, 54))
	PropBuilder.CreateMarketStall(worldFolder, szPos + Vector3.new(28, 0.5, 6), -90, Color3.fromRGB(58, 118, 168))
	PropBuilder.CreateMarketStall(worldFolder, szPos + Vector3.new(22, 0.5, -26), -145, Color3.fromRGB(72, 146, 86))
	PropBuilder.CreateCrateAndBarrelCluster(worldFolder, szPos + Vector3.new(-24, 0.5, 22))
	PropBuilder.CreateCrateAndBarrelCluster(worldFolder, szPos + Vector3.new(22, 0.5, 22))
	PropBuilder.CreateHayBale(worldFolder, szPos + Vector3.new(-32, 0.5, -16), 18)
	PropBuilder.CreateHayBale(worldFolder, szPos + Vector3.new(-34, 0.5, -11), -24)

	for i = 0, 5 do
		local ang = math.rad(i * 60 + 30)
		local lp = szPos + Vector3.new(math.cos(ang) * 38, 0.5, math.sin(ang) * 38)
		PropBuilder.CreateLanternPost(worldFolder, lp, -math.deg(ang))
	end
	PropBuilder.CreateBannerPole(worldFolder, szPos + Vector3.new(-12, 0.5, 42), Color3.fromRGB(224, 152, 54), 0)
	PropBuilder.CreateBannerPole(worldFolder, szPos + Vector3.new(12, 0.5, 42), Color3.fromRGB(68, 128, 186), 0)
	PropBuilder.CreateFenceSegment(worldFolder, szPos + Vector3.new(-28, 0.5, 44), 14, 0)
	PropBuilder.CreateFenceSegment(worldFolder, szPos + Vector3.new(28, 0.5, 44), 14, 0)

	-- Golet & kemerli kopru
	PropBuilder.CreatePondAndBridge(worldFolder, GameConfig.WORLD.PondCenter)

	-- Merkez ele gecirme bayragi aniti
	flagBannerPart = PropBuilder.CreateCaptureMonument(worldFolder, GameConfig.WORLD.FlagPosition)

	-- Dunya Bossu Harabe Arenasi
	PropBuilder.CreateBossArena(worldFolder, GameConfig.WORLD.BossArenaCenter)

	-- Parlayan dev Ember Mantarlari
	local mushroomColors = {
		Color3.fromRGB(248, 138, 56),
		Color3.fromRGB(242, 186, 72),
		Color3.fromRGB(226, 94, 152),
	}
	for i = 1, 14 do
		local ang = math.rad(i * 25.7)
		local dist = 82 + (i % 3) * 44
		local pos = Vector3.new(math.cos(ang) * dist, 6, math.sin(ang) * dist)
		if (pos - szPos).Magnitude > 54 and (pos - GameConfig.WORLD.BossArenaCenter).Magnitude > 44 then
			PropBuilder.CreateGiantMushroom(worldFolder, pos, 0.9 + (i % 3) * 0.25, mushroomColors[((i - 1) % #mushroomColors) + 1])
		end
	end

	-- Cok katmanli Cam & Mese agaclari
	for i = 1, 28 do
		local ang = math.rad(i * 12.8 + 6)
		local dist = 96 + (i % 4) * 34
		local pos = Vector3.new(math.cos(ang) * dist, 6, math.sin(ang) * dist)
		if (pos - szPos).Magnitude > 58 and (pos - GameConfig.WORLD.PondCenter).Magnitude > 34 and (pos - GameConfig.WORLD.BossArenaCenter).Magnitude > 46 then
			PropBuilder.CreateStylizedTree(worldFolder, pos, 0.85 + (i % 3) * 0.2, i % 2 == 0)
		end
	end

	-- Tas ve demir kayalari
	for i = 1, 16 do
		local ang = math.rad(i * 22.5 + 4)
		local dist = 84 + (i % 3) * 46
		local pos = Vector3.new(math.cos(ang) * dist, 6, math.sin(ang) * dist)
		if (pos - szPos).Magnitude > 58 and (pos - GameConfig.WORLD.BossArenaCenter).Magnitude > 44 then
			createRock(worldFolder, pos, 0.9 + (i % 2) * 0.35, i % 3 == 0)
		end
	end
end

function WorldBuilder.StartCycles(clanService: any, mantarService: any, notifyRemote: RemoteEvent)
	-- Yumusak gun/gece dongusu + ay isigi / gun batimi renk dengesi + gece parlayan isiklar
	task.spawn(function()
		local clockPerSecond = 24 / (GameConfig.WORLD.DayCycleMinutes * 60)
		while true do
			task.wait(0.25)
			local t = (Lighting.ClockTime + clockPerSecond * 0.25) % 24
			Lighting.ClockTime = t
			local isNight = t < 6.2 or t > 18.8
			local targetBrightness = if isNight then 3.2 else 1.6
			Lighting.Ambient = if isNight then Color3.fromRGB(72, 82, 112) else Color3.fromRGB(104, 86, 68)
			Lighting.OutdoorAmbient = if isNight then Color3.fromRGB(98, 112, 148) else Color3.fromRGB(158, 134, 108)
			for _, pl in ipairs(PropBuilder.GetNightLights()) do
				if pl.Parent then
					pl.Brightness = targetBrightness
				end
			end
		end
	end)

	-- Merkez bayrak ele gecirme kontrolu
	task.spawn(function()
		while true do
			task.wait(1)
			local counts: { [string]: number } = {}
			for _, player in ipairs(Players:GetPlayers()) do
				if player:GetAttribute("InMenu") == true then
					continue
				end
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp then
					local dist = (hrp.Position - GameConfig.WORLD.FlagPosition).Magnitude
					if dist <= GameConfig.WORLD.FlagCaptureRadius then
						local cid = clanService.GetPlayerClanId(player)
						if cid then
							counts[cid] = (counts[cid] or 0) + 1
						end
					end
				end
			end

			local dominantClan: string? = nil
			local dominantCount = 0
			local tied = false
			for cid, cnt in pairs(counts) do
				if cnt > dominantCount then
					dominantClan = cid
					dominantCount = cnt
					tied = false
				elseif cnt == dominantCount then
					tied = true
				end
			end

			if dominantClan and not tied then
				if dominantClan ~= flagOwnerClanId then
					if capturingClanId == dominantClan then
						flagCaptureProgress += 1
					else
						capturingClanId = dominantClan
						flagCaptureProgress = 1
					end

					if flagCaptureProgress >= GameConfig.WORLD.FlagCaptureSeconds then
						flagOwnerClanId = dominantClan
						flagCaptureProgress = 0
						mantarService.SetFlagOwnerClan(flagOwnerClanId)
						local clan = clanService.GetClanById(dominantClan)
						if flagBannerPart and clan then
							flagBannerPart.Color = clan.Color
						end
						if clan then
							for _, p in ipairs(Players:GetPlayers()) do
								notifyRemote:FireClient(p, ("%s merkez bayrağı ele geçirdi! (2x Mantar bonusu)"):format(clan.Name))
							end
						end
					end
				end
			else
				flagCaptureProgress = math.max(0, flagCaptureProgress - 1)
			end
		end
	end)
end

return WorldBuilder
