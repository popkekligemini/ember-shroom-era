--!strict
-- WorldBuilder.luau
-- Sıcak aydınlatılmış stilize ortaçağ adası: yeşil tepeler, Güvenli Bölge (SafeZone),
-- merkez bayrak, parlayan dev mantarlar, ağaçlar/kayalar, kamp ateşi, çağ yükseltmeli
-- Belediye Binası prefab modelleri ve yumuşak gün/gece döngüsü.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Blueprints = require(Shared:WaitForChild("Blueprints"))

local WorldBuilder = {}

local worldFolder: Folder
local builtFolder: Folder
local flagBannerPart: BasePart? = nil
local flagOwnerClanId: string? = nil
local flagCaptureProgress = 0
local capturingClanId: string? = nil

local function makePart(props: {
	Name: string,
	Size: Vector3,
	Position: Vector3,
	Color: Color3,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	CanCollide: boolean?,
	Parent: Instance,
	Orientation: Vector3?,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.Position = props.Position
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Shape = props.Shape or Enum.PartType.Block
	p.Transparency = props.Transparency or 0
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

local function createGiantMushroom(parent: Instance, pos: Vector3, scale: number, capColor: Color3)
	local model = Instance.new("Model")
	model.Name = "ParlayanMantar"

	makePart({
		Name = "Govde",
		Size = Vector3.new(2.6 * scale, 10 * scale, 2.6 * scale),
		Position = pos + Vector3.new(0, 5 * scale, 0),
		Color = Color3.fromRGB(234, 218, 186),
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})

	local cap = makePart({
		Name = "Sapka",
		Size = Vector3.new(10 * scale, 3.4 * scale, 10 * scale),
		Position = pos + Vector3.new(0, 10.6 * scale, 0),
		Color = capColor,
		Material = Enum.Material.Neon,
		Shape = Enum.PartType.Ball,
		Parent = model,
	})

	local light = Instance.new("PointLight")
	light.Color = capColor
	light.Range = 24 * scale
	light.Brightness = 1.6
	light.Parent = cap

	-- Toplama prompt'u
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Mantar Topla"
	prompt.ObjectText = "Parlayan Mantar"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 14
	prompt.Parent = cap

	model.PrimaryPart = cap
	model.Parent = parent
end

local function createTree(parent: Instance, pos: Vector3, scale: number)
	local model = Instance.new("Model")
	model.Name = "Agac"

	local trunk = makePart({
		Name = "Govde",
		Size = Vector3.new(2 * scale, 9 * scale, 2 * scale),
		Position = pos + Vector3.new(0, 4.5 * scale, 0),
		Color = Color3.fromRGB(118, 84, 52),
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	makePart({
		Name = "YaprakAlt",
		Size = Vector3.new(9 * scale, 5 * scale, 9 * scale),
		Position = pos + Vector3.new(0, 9.5 * scale, 0),
		Color = Color3.fromRGB(78, 138, 66),
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	makePart({
		Name = "YaprakUst",
		Size = Vector3.new(6 * scale, 4 * scale, 6 * scale),
		Position = pos + Vector3.new(0, 13 * scale, 0),
		Color = Color3.fromRGB(102, 162, 74),
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Odun Kes"
	prompt.ObjectText = "Meşe Ağacı"
	prompt.HoldDuration = 0.7
	prompt.MaxActivationDistance = 12
	prompt.Parent = trunk

	model.PrimaryPart = trunk
	model.Parent = parent
end

local function createRock(parent: Instance, pos: Vector3, scale: number, hasIron: boolean)
	local rock = makePart({
		Name = if hasIron then "DemirKayasi" else "TasKayasi",
		Size = Vector3.new(6 * scale, 4.5 * scale, 5.5 * scale),
		Position = pos + Vector3.new(0, 2 * scale, 0),
		Color = if hasIron then Color3.fromRGB(112, 124, 138) else Color3.fromRGB(138, 140, 144),
		Material = Enum.Material.Slate,
		Orientation = Vector3.new(0, math.random(0, 360), 0),
		Parent = parent,
	})

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = if hasIron then "Demir Kaz" else "Taş Kaz"
	prompt.ObjectText = if hasIron then "Demir Damarı" else "Kaya"
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 12
	prompt.Parent = rock
end

local function createCampfire(parent: Instance, pos: Vector3)
	local model = Instance.new("Model")
	model.Name = "KampAtesi"

	for i = 0, 5 do
		local ang = math.rad(i * 60)
		makePart({
			Name = "Tas",
			Size = Vector3.new(1.8, 1.2, 1.8),
			Position = pos + Vector3.new(math.cos(ang) * 3.2, 0.6, math.sin(ang) * 3.2),
			Color = Color3.fromRGB(124, 122, 118),
			Material = Enum.Material.Slate,
			Parent = model,
		})
	end

	local flame = makePart({
		Name = "Alev",
		Size = Vector3.new(2.2, 3.0, 2.2),
		Position = pos + Vector3.new(0, 1.6, 0),
		Color = Color3.fromRGB(255, 148, 48),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = model,
	})

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 168, 78)
	light.Range = 28
	light.Brightness = 2.4
	light.Parent = flame

	model.Parent = parent
end

function WorldBuilder.BuildTownHallPrefab(era: number, cframe: CFrame, clanId: string, clanColor: Color3): Model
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

	-- Çatı
	makePart({
		Name = "Cati",
		Size = Vector3.new(bp.Size.X + 2, 2.8, bp.Size.Z + 2),
		Position = base.Position + Vector3.new(0, bp.Size.Y / 2 + 1.2, 0),
		Color = bp.AccentColor,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})

	-- Klan sancağı
	makePart({
		Name = "SancakDiregi",
		Size = Vector3.new(0.8, 12, 0.8),
		Position = base.Position + Vector3.new(0, bp.Size.Y / 2 + 7, 0),
		Color = Color3.fromRGB(92, 68, 44),
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	makePart({
		Name = "KlanSancagi",
		Size = Vector3.new(5, 3.2, 0.4),
		Position = base.Position + Vector3.new(2.7, bp.Size.Y / 2 + 10.5, 0),
		Color = clanColor,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = model,
	})

	if era >= 3 then
		-- Kale Çağı köşe burçları
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				makePart({
					Name = "Burc",
					Size = Vector3.new(5, bp.Size.Y + 6, 5),
					Position = base.Position + Vector3.new(sx * (bp.Size.X / 2 - 1), 3, sz * (bp.Size.Z / 2 - 1)),
					Color = bp.Color,
					Material = Enum.Material.Slate,
					Parent = model,
				})
			end
		end
	end

	model.PrimaryPart = base
	model:PivotTo(CFrame.new(cframe.Position + Vector3.new(0, bp.Size.Y / 2, 0)))
	model.Parent = builtFolder
	return model
end

function WorldBuilder.GetBuiltFolder(): Folder
	return builtFolder
end

function WorldBuilder.Build()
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

	-- Okyanus zemini
	makePart({
		Name = "Su",
		Size = Vector3.new(1200, 4, 1200),
		Position = Vector3.new(0, -1, 0),
		Color = Color3.fromRGB(58, 126, 152),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.25,
		CanCollide = false,
		Parent = worldFolder,
	})

	-- Ana ada zemini (yeşil çimen)
	makePart({
		Name = "AdaZemini",
		Size = Vector3.new(GameConfig.WORLD.IslandRadius * 2, 8, GameConfig.WORLD.IslandRadius * 2),
		Position = Vector3.new(0, 2, 0),
		Color = Color3.fromRGB(102, 152, 76),
		Material = Enum.Material.SmoothPlastic,
		Parent = worldFolder,
	})

	-- Sıcak stilize tepeler
	local hills = {
		{ Pos = Vector3.new(-120, 6, -40), Size = Vector3.new(95, 14, 95) },
		{ Pos = Vector3.new(125, 6, -35), Size = Vector3.new(90, 12, 88) },
		{ Pos = Vector3.new(-110, 6, 120), Size = Vector3.new(105, 16, 95) },
		{ Pos = Vector3.new(120, 6, 115), Size = Vector3.new(92, 13, 96) },
	}
	for i, h in ipairs(hills) do
		makePart({
			Name = "Tepe_" .. tostring(i),
			Size = h.Size,
			Position = h.Pos,
			Color = Color3.fromRGB(92, 138, 68),
			Material = Enum.Material.SmoothPlastic,
			Parent = worldFolder,
		})
	end

	-- Güvenli Bölge (SafeZone) meydanı + Spawn
	local szPos = GameConfig.WORLD.SafeZoneCenter
	makePart({
		Name = "SafeZonePlatform",
		Size = Vector3.new(GameConfig.WORLD.SafeZoneRadius * 2, 1.2, GameConfig.WORLD.SafeZoneRadius * 2),
		Position = szPos - Vector3.new(0, 0.2, 0),
		Color = Color3.fromRGB(178, 168, 146),
		Material = Enum.Material.Slate,
		Parent = worldFolder,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SafeZoneSpawn"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = szPos + Vector3.new(0, 0.5, 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Color = Color3.fromRGB(224, 198, 144)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = worldFolder

	createCampfire(worldFolder, szPos + Vector3.new(0, 0.4, 12))

	-- Merkez Ele Geçirme Bayrağı (2x Mantar bonusu)
	local flagPos = GameConfig.WORLD.FlagPosition
	makePart({
		Name = "BayrakPlatformu",
		Size = Vector3.new(GameConfig.WORLD.FlagCaptureRadius * 2, 1.2, GameConfig.WORLD.FlagCaptureRadius * 2),
		Position = flagPos - Vector3.new(0, 0.2, 0),
		Color = Color3.fromRGB(156, 146, 128),
		Material = Enum.Material.Slate,
		Parent = worldFolder,
	})
	makePart({
		Name = "BayrakDiregi",
		Size = Vector3.new(1.2, 24, 1.2),
		Position = flagPos + Vector3.new(0, 12, 0),
		Color = Color3.fromRGB(92, 74, 54),
		Material = Enum.Material.WoodPlanks,
		Parent = worldFolder,
	})
	flagBannerPart = makePart({
		Name = "MerkezBayrak",
		Size = Vector3.new(9, 5, 0.5),
		Position = flagPos + Vector3.new(5, 20, 0),
		Color = Color3.fromRGB(238, 198, 102),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = worldFolder,
	})

	-- Parlayan dev mantarlar
	local mushroomColors = {
		Color3.fromRGB(246, 134, 58),
		Color3.fromRGB(236, 178, 72),
		Color3.fromRGB(218, 96, 148),
	}
	for i = 1, 12 do
		local ang = math.rad(i * 30)
		local dist = 75 + (i % 3) * 42
		local pos = Vector3.new(math.cos(ang) * dist, 6, math.sin(ang) * dist)
		createGiantMushroom(worldFolder, pos, 0.9 + (i % 3) * 0.25, mushroomColors[((i - 1) % #mushroomColors) + 1])
	end

	-- Ağaçlar
	for i = 1, 20 do
		local ang = math.rad(i * 18 + 9)
		local dist = 95 + (i % 4) * 32
		local pos = Vector3.new(math.cos(ang) * dist, 6, math.sin(ang) * dist)
		if (pos - szPos).Magnitude > GameConfig.WORLD.SafeZoneRadius + 16 then
			createTree(worldFolder, pos, 0.85 + (i % 3) * 0.2)
		end
	end

	-- Taş ve demir kayaları
	for i = 1, 14 do
		local ang = math.rad(i * 25.7 + 4)
		local dist = 80 + (i % 3) * 48
		local pos = Vector3.new(math.cos(ang) * dist, 6, math.sin(ang) * dist)
		if (pos - szPos).Magnitude > GameConfig.WORLD.SafeZoneRadius + 18 then
			createRock(worldFolder, pos, 0.9 + (i % 2) * 0.35, i % 3 == 0)
		end
	end
end

function WorldBuilder.StartCycles(clanService: any, mantarService: any, notifyRemote: RemoteEvent)
	-- Yumuşak gün/gece döngüsü
	task.spawn(function()
		local clockPerSecond = 24 / (GameConfig.WORLD.DayCycleMinutes * 60)
		while true do
			task.wait(0.25)
			Lighting.ClockTime = (Lighting.ClockTime + clockPerSecond * 0.25) % 24
		end
	end)

	-- Merkez bayrak ele geçirme kontrolü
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
