--!strict
-- Ember Shroom Era: Civilizations (v0.3)
-- Merkezi oyun ayarlari: 100 oyuncu notlari, Mantar ekonomisi, Yas/Boy buyumesi, 3 Cag, silahlar, harita.

local GameConfig = {}

GameConfig.VERSION = "0.3.0"
GameConfig.GAME_TITLE = "Ember Shroom Era: Civilizations"

-- 100 oyunculu sunucu performans notlari:
-- * Roblox Creator Hub -> Place -> Server Size -> Max Players: 100 olarak ayarlanmalidir.
-- * StreamingEnabled acik tutulur (default.project.json: MinRadius=64, TargetRadius=256).
-- * Sunucu yalnizca kalici PlayerData saklar; harita bloklari sunucu basina sifirlanir.
-- * VFX/parcacik efektleri yalnizca istemcide (client) oynatilir.
GameConfig.MAX_PLAYERS = 100

GameConfig.MANTAR = {
	Name = "Mantar",
	PassivePerMinute = 5,
	TickIntervalSeconds = 60,
	FlagControlMultiplier = 2,
	ForageReward = 3,
	KillReward = 15,
	StructureBreakReward = 8,
	WorldBossReward = 75,
	StartingMantar = 50,
}

GameConfig.GROWTH = {
	StartingAge = 12,
	AdultAge = 22,
	Immortal = true, -- Yas siniri yok, yasliliktan olum yok (boy 1.00'da sabitlenir)
	AgeTickSeconds = 200, -- Menude degilken her 200 saniyede +1 yas
	MinHeightScale = 0.72,
	MaxHeightScale = 1.0,
	Stages = {
		{ MaxAge = 13, Label = "Çocuk" },
		{ MaxAge = 17, Label = "Genç" },
		{ MaxAge = 21, Label = "Delikanlı" },
		{ MaxAge = 54, Label = "Yetişkin" },
		{ MaxAge = 99, Label = "Bilge" },
	},
	ElderFallbackLabel = "Bilge",
}

GameConfig.WORLD = {
	IslandRadius = 280,
	GroundY = 6,
	SafeZoneCenter = Vector3.new(0, 6, -135),
	SafeZoneRadius = 48,
	FlagPosition = Vector3.new(0, 6, 0),
	FlagCaptureRadius = 22,
	FlagCaptureSeconds = 12,
	PondCenter = Vector3.new(-72, 4.6, -42),
	BossArenaCenter = Vector3.new(0, 6, 148),
	DayCycleMinutes = 18,
	StartClockTime = 16.6, -- Altin gun batimi sicakligi
	GridSize = 4,
	MaxBuildDistance = 65,
}

GameConfig.BUILD_LIMITS = {
	MaxStructuresPerPlayer = 12,
	MaxStructuresPerClan = 48,
	HammerProgressPerHit = 25,
	MaxClanMembers = 12,
}

export type EraDefinition = {
	Id: number,
	Name: string,
	DisplayName: string,
	Description: string,
	Color: Color3,
	UpgradeCost: { [string]: number },
	TownHallHealth: number,
}

GameConfig.ERAS = {
	[1] = {
		Id = 1,
		Name = "Tas",
		DisplayName = "Taş Çağı",
		Description = "Basit ahşap barınaklar, mızraklar ve ilk mantar tarlaları.",
		Color = Color3.fromRGB(168, 148, 120),
		UpgradeCost = {},
		TownHallHealth = 600,
	},
	[2] = {
		Id = 2,
		Name = "Demir",
		DisplayName = "Demir Çağı",
		Description = "Demirci ocakları, güçlendirilmiş surlar ve ağır silahlar.",
		Color = Color3.fromRGB(130, 144, 162),
		UpgradeCost = {
			Odun = 80,
			Tas = 60,
			Demir = 25,
			MantarOz = 15,
		},
		TownHallHealth = 1200,
	},
	[3] = {
		Id = 3,
		Name = "Kale",
		DisplayName = "Kale Çağı",
		Description = "Büyük kuleler, demir kapılar, koçbaşı kuşatmaları ve efsanevi zırhlar.",
		Color = Color3.fromRGB(224, 174, 72),
		UpgradeCost = {
			Odun = 160,
			Tas = 140,
			Demir = 75,
			MantarOz = 40,
		},
		TownHallHealth = 2200,
	},
} :: { [number]: EraDefinition }

GameConfig.RESOURCES = {
	Odun = { DisplayName = "Odun", Color = Color3.fromRGB(138, 92, 54) },
	Tas = { DisplayName = "Taş", Color = Color3.fromRGB(145, 148, 152) },
	Demir = { DisplayName = "Demir", Color = Color3.fromRGB(178, 190, 204) },
	MantarOz = { DisplayName = "Mantar Özü", Color = Color3.fromRGB(238, 142, 66) },
}

GameConfig.STARTING_RESOURCES = {
	Odun = 35,
	Tas = 25,
	Demir = 5,
	MantarOz = 8,
}

export type WeaponDefinition = {
	Id: string,
	DisplayName: string,
	Damage: number,
	HeavyMultiplier: number,
	StructureMultiplier: number,
	Range: number,
	Cooldown: number,
	IsRanged: boolean,
	ProjectileSpeed: number?,
	HasShield: boolean?,
	Description: string,
	Color: Color3,
}

GameConfig.WEAPONS = {
	Mizrak = {
		Id = "Mizrak",
		DisplayName = "Mızrak",
		Damage = 18,
		HeavyMultiplier = 1.6,
		StructureMultiplier = 0.65,
		Range = 10.5,
		Cooldown = 0.58,
		IsRanged = false,
		Description = "Uzun menzilli dengeli dürtme silahı.",
		Color = Color3.fromRGB(152, 112, 72),
	},
	KilicKalkan = {
		Id = "KilicKalkan",
		DisplayName = "Kılıç + Kalkan",
		Damage = 21,
		HeavyMultiplier = 1.5,
		StructureMultiplier = 0.75,
		Range = 7.5,
		Cooldown = 0.48,
		IsRanged = false,
		HasShield = true,
		Description = "Hızlı kombo ve güçlü savuşturma (parry) desteği.",
		Color = Color3.fromRGB(186, 194, 206),
	},
	Balta = {
		Id = "Balta",
		DisplayName = "Balta",
		Damage = 28,
		HeavyMultiplier = 1.8,
		StructureMultiplier = 2.2,
		Range = 7.0,
		Cooldown = 0.82,
		IsRanged = false,
		Description = "Ağır saldırı ve sur/yapı yıkmada 2.2x hasar.",
		Color = Color3.fromRGB(122, 96, 86),
	},
	Yay = {
		Id = "Yay",
		DisplayName = "Yay",
		Damage = 20,
		HeavyMultiplier = 1.55,
		StructureMultiplier = 0.5,
		Range = 95,
		Cooldown = 0.75,
		IsRanged = true,
		ProjectileSpeed = 140,
		Description = "Uzak mesafeden hassas ok atışı.",
		Color = Color3.fromRGB(126, 94, 58),
	},
} :: { [string]: WeaponDefinition }

GameConfig.COMBAT = {
	ComboResetSeconds = 1.6,
	ComboMultipliers = { 1.0, 1.15, 1.45 },
	DashCooldown = 3.0,
	DashImpulse = 62,
	ParryWindowSeconds = 0.42,
	ParryCooldown = 2.4,
	ParryDamageReduction = 0.8,
}

GameConfig.DATASTORE = {
	StoreName = "EmberShroomEra_PlayerData_v01",
	AutoSaveIntervalSeconds = 120,
	MaxRetries = 3,
}

return GameConfig
