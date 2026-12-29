--!strict
-- Ember Shroom Era: Civilizations (v0.1)
-- 3 Kademeli Üretim (Crafting) Sistemi:
--   Tier 1: Envanter içi hızlı üretim
--   Tier 2: Çalışma Masası (Crafting Table)
--   Tier 3: Demirci Ocağı / Mantar Sunağı

export type CraftingRecipe = {
	Id: string,
	DisplayName: string,
	Tier: number, -- 1, 2 veya 3
	StationName: string,
	RequiredEra: number,
	Category: string, -- "Resource", "Weapon", "Consumable", "Tool"
	Outputs: { [string]: number },
	WeaponId: string?,
	Ingredients: { [string]: number },
	Description: string,
}

local CraftingRecipes: { [string]: CraftingRecipe } = {
	-- TIER 1: Envanter İçi Hızlı Üretim
	MantarMerhemi = {
		Id = "MantarMerhemi",
		DisplayName = "Mantar Merhemi",
		Tier = 1,
		StationName = "Envanter",
		RequiredEra = 1,
		Category = "Consumable",
		Outputs = { MantarMerhemi = 1 },
		Ingredients = { MantarOz = 3, Odun = 2 },
		Description = "Hızlıca 35 can yenileyen sıcak mantar merhemi.",
	},
	AhsapMizrak = {
		Id = "AhsapMizrak",
		DisplayName = "Mızrak (Temel)",
		Tier = 1,
		StationName = "Envanter",
		RequiredEra = 1,
		Category = "Weapon",
		WeaponId = "Mizrak",
		Outputs = { Mizrak = 1 },
		Ingredients = { Odun = 12, Tas = 6 },
		Description = "Uzun menzilli temel mızrak.",
	},
	OdunTakviyesi = {
		Id = "OdunTakviyesi",
		DisplayName = "İşlenmiş Taş Blok",
		Tier = 1,
		StationName = "Envanter",
		RequiredEra = 1,
		Category = "Resource",
		Outputs = { Tas = 8 },
		Ingredients = { Odun = 6, MantarOz = 1 },
		Description = "Hızlı inşaat için odun takviyesiyle taş dönüştürme.",
	},

	-- TIER 2: Çalışma Masası (Crafting Table)
	KilicKalkanUretim = {
		Id = "KilicKalkanUretim",
		DisplayName = "Kılıç + Kalkan Seti",
		Tier = 2,
		StationName = "Çalışma Masası",
		RequiredEra = 1,
		Category = "Weapon",
		WeaponId = "KilicKalkan",
		Outputs = { KilicKalkan = 1 },
		Ingredients = { Odun = 16, Tas = 12, Demir = 4 },
		Description = "Savuşturma (parry) yapabilen dengeli kılıç ve kalkan.",
	},
	YayUretim = {
		Id = "YayUretim",
		DisplayName = "Avcı Yayı",
		Tier = 2,
		StationName = "Çalışma Masası",
		RequiredEra = 1,
		Category = "Weapon",
		WeaponId = "Yay",
		Outputs = { Yay = 1 },
		Ingredients = { Odun = 20, MantarOz = 4 },
		Description = "Uzak mesafe çatışmalar için esnek ahşap yay.",
	},
	KlanSancagiMalzemesi = {
		Id = "KlanSancagiMalzemesi",
		DisplayName = "Savaş İksiri",
		Tier = 2,
		StationName = "Çalışma Masası",
		RequiredEra = 2,
		Category = "Consumable",
		Outputs = { SavasIksiri = 1 },
		Ingredients = { MantarOz = 8, Demir = 2 },
		Description = "Kısa süreliğine saldırı ve koşu gücü artırır.",
	},

	-- TIER 3: Demirci Ocağı / Mantar Sunağı
	DuvarKiranBalta = {
		Id = "DuvarKiranBalta",
		DisplayName = "Duvar Kıran Balta",
		Tier = 3,
		StationName = "Demirci Ocağı",
		RequiredEra = 2,
		Category = "Weapon",
		WeaponId = "Balta",
		Outputs = { Balta = 1 },
		Ingredients = { Odun = 22, Tas = 16, Demir = 14 },
		Description = "Rakip surlara ve kapılara 2.2x hasar veren ağır savaş baltası.",
	},
	DemirKulce = {
		Id = "DemirKulce",
		DisplayName = "Arıtılmış Demir Külçe",
		Tier = 3,
		StationName = "Demirci Ocağı",
		RequiredEra = 2,
		Category = "Resource",
		Outputs = { Demir = 10 },
		Ingredients = { Tas = 14, MantarOz = 6 },
		Description = "Mantar ateşinde eritilmiş yüksek verimli demir külçe.",
	},
	EmberSunakKutsamasi = {
		Id = "EmberSunakKutsamasi",
		DisplayName = "Mantar Sunağı Özü",
		Tier = 3,
		StationName = "Mantar Sunağı",
		RequiredEra = 3,
		Category = "Resource",
		Outputs = { MantarOz = 12 },
		Ingredients = { Odun = 18, Tas = 18, Demir = 10 },
		Description = "Kale Çağı kuşatmaları için yoğunlaştırılmış parlayan öz.",
	},
}

return CraftingRecipes
