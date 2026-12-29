--!strict
-- Ember Shroom Era: Civilizations (v0.1)
-- Merkezi oyun ayarları: 100 oyuncu notları, Mantar ekonomisi, 3 Çağ, silah istatistikleri.

local GameConfig = {}

GameConfig.VERSION = "0.1.0"
GameConfig.GAME_TITLE = "Ember Shroom Era: Civilizations"

-- 100 oyunculu sunucu performans notları:
-- * Roblox Creator Hub → Place → Server Size → Max Players: 100 olarak ayarlanmalıdır.
-- * StreamingEnabled açık tutulur (default.project.json: MinRadius=64, TargetRadius=256).
-- * Sunucu yalnızca kalıcı PlayerData saklar; harita blokları sunucu başına sıfırlanır.
-- * VFX/parçacık efektleri yalnızca istemcide (client) oynatılır.
GameConfig.MAX_PLAYERS = 100

-- Para birimi: Mantar (kalıcı, yalnızca PlayerData içinde saklanır)
GameConfig.MANTAR = {
	Name = "Mantar",
	PassivePerMinute = 5,         -- Aktif oynarken dakikada +5 Mantar
	TickIntervalSeconds = 60,     -- Her 60 saniyede bir kontrol
	FlagControlMultiplier = 2,    -- Merkez bayrak kontrol edildiğinde 2x bonus
	ForageReward = 3,             -- Mantar toplama ödülü
	KillReward = 15,              -- Rakip alt etme ödülü
	StructureBreakReward = 8,     -- Rakip yapı yıkma ödülü
	WorldBossReward = 75,         -- Dünya Bossu katılım ödülü
	StartingMantar = 50,          -- Yeni oyuncu başlangıç Mantar miktarı
	-- Passive ödül yalnızca InMenu == false VE InSafeZone == false iken verilir.
}

-- Güvenli Bölge (Safe Zone) ve Merkez Bayrak koordinatları
GameConfig.WORLD = {
	IslandRadius = 260,
	SafeZoneCenter = Vector3.new(0, 6, -155),
	SafeZoneRadius = 42,
	FlagPosition = Vector3.new(0, 6, 0),
	FlagCaptureRadius = 20,
	FlagCaptureSeconds = 12,
	DayCycleMinutes = 18,         -- Tam gün/gece döngüsü süresi
	StartClockTime = 14.5,
	GridSize = 4,                 -- Yapı yerleştirme ızgarası (stud)
	MaxBuildDistance = 65,        -- Oyuncudan en fazla yerleştirme mesafesi
}

-- Yapı limitleri (100 oyuncu performans koruması)
GameConfig.BUILD_LIMITS = {
	MaxStructuresPerPlayer = 12,
	MaxStructuresPerClan = 48,
	HammerProgressPerHit = 25,    -- Her çekiç vuruşunda +%25 tamamlanma (4 vuruşta biter)
	MaxClanMembers = 12,
}

-- 3 Çağ: Taş → Demir → Kale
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
		UpgradeCost = {}, -- Başlangıç çağı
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

-- Sunucu içi kaynak tanımları (kalıcı değil, klan/oyuncu başına her sunucuda sıfırdan başlar)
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

-- 4 Silah Tipi ve Savaş Ayarları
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
		StructureMultiplier = 2.2, -- Duvar kıran!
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

-- DataStore ayarları
GameConfig.DATASTORE = {
	StoreName = "EmberShroomEra_PlayerData_v01",
	AutoSaveIntervalSeconds = 120,
	MaxRetries = 3,
}

return GameConfig
