--!strict
-- DataService.luau (v0.3)
-- Yalnızca kalıcı PlayerData saklar: Mantar, Yaş, açılan ırklar/büyüler/ünvanlar, temel istatistikler.
-- Sunucu başına sıfırlanan klan veya harita blokları buraya YAZILMAZ.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Races = require(Shared:WaitForChild("Races"))

export type PlayerData = {
	Version: number,
	Mantar: number,
	Age: number,
	SelectedRace: string,
	UnlockedRaces: { [string]: boolean },
	UnlockedSpells: { [string]: boolean },
	UnlockedTitles: { [string]: boolean },
	ActiveTitle: string,
	Stats: {
		Kills: number,
		Deaths: number,
		StructuresBuilt: number,
		StructuresDestroyed: number,
		MantarForaged: number,
		MinutesPlayed: number,
	},
}

local DataService = {}

local store: DataStore? = nil
local cache: { [number]: PlayerData } = {}
local dirty: { [number]: boolean } = {}
local initialized = false

local function getDefaultData(): PlayerData
	return {
		Version = 2,
		Mantar = GameConfig.MANTAR.StartingMantar,
		Age = GameConfig.GROWTH.StartingAge,
		SelectedRace = "Insan",
		UnlockedRaces = {
			Insan = true,
			Ork = true,
		},
		UnlockedSpells = {},
		UnlockedTitles = {
			YeniGezgin = true,
		},
		ActiveTitle = "YeniGezgin",
		Stats = {
			Kills = 0,
			Deaths = 0,
			StructuresBuilt = 0,
			StructuresDestroyed = 0,
			MantarForaged = 0,
			MinutesPlayed = 0,
		},
	}
end

local function reconcile(loaded: any): PlayerData
	local defaults = getDefaultData()
	if type(loaded) ~= "table" then
		return defaults
	end

	defaults.Mantar = if type(loaded.Mantar) == "number" then math.max(0, math.floor(loaded.Mantar)) else defaults.Mantar
	if type(loaded.Age) == "number" then
		defaults.Age = math.max(GameConfig.GROWTH.StartingAge, math.floor(loaded.Age))
	end
	if type(loaded.UnlockedRaces) == "table" then
		for raceId, unlocked in pairs(loaded.UnlockedRaces) do
			if type(raceId) == "string" and unlocked == true then
				defaults.UnlockedRaces[raceId] = true
			end
		end
	end
	if type(loaded.SelectedRace) == "string" and Races[loaded.SelectedRace] and defaults.UnlockedRaces[loaded.SelectedRace] then
		defaults.SelectedRace = loaded.SelectedRace
	end
	if type(loaded.UnlockedSpells) == "table" then
		for spellId, unlocked in pairs(loaded.UnlockedSpells) do
			if type(spellId) == "string" and unlocked == true then
				defaults.UnlockedSpells[spellId] = true
			end
		end
	end
	if type(loaded.UnlockedTitles) == "table" then
		for titleId, unlocked in pairs(loaded.UnlockedTitles) do
			if type(titleId) == "string" and unlocked == true then
				defaults.UnlockedTitles[titleId] = true
			end
		end
	end
	if type(loaded.ActiveTitle) == "string" and defaults.UnlockedTitles[loaded.ActiveTitle] then
		defaults.ActiveTitle = loaded.ActiveTitle
	end
	if type(loaded.Stats) == "table" then
		for k, v in pairs(defaults.Stats) do
			local lv = loaded.Stats[k]
			if type(lv) == "number" and lv >= 0 then
				(defaults.Stats :: any)[k] = math.floor(lv)
			else
				(defaults.Stats :: any)[k] = v
			end
		end
	end
	return defaults
end

local function getStore(): DataStore?
	if store then
		return store
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(GameConfig.DATASTORE.StoreName)
	end)
	if ok then
		store = result
		return store
	else
		warn("[DataService] DataStore erişimi yok (Studio API kapalı olabilir):", result)
		return nil
	end
end

local function keyFor(userId: number): string
	return "player_" .. tostring(userId)
end

function DataService.LoadPlayer(player: Player): PlayerData
	local ds = getStore()
	local loadedData: any = nil

	if ds then
		for attempt = 1, GameConfig.DATASTORE.MaxRetries do
			local ok, result = pcall(function()
				return ds:GetAsync(keyFor(player.UserId))
			end)
			if ok then
				loadedData = result
				break
			end
			warn(("[DataService] Load deneme %d başarısız (%s): %s"):format(attempt, player.Name, tostring(result)))
			task.wait(0.8 * attempt)
		end
	end

	local data = reconcile(loadedData)
	cache[player.UserId] = data
	dirty[player.UserId] = false
	DataService.SyncAttributes(player)
	return data
end

function DataService.SavePlayer(player: Player): boolean
	local userId = player.UserId
	local data = cache[userId]
	if not data then
		return false
	end

	local ds = getStore()
	if not ds then
		return false
	end

	for attempt = 1, GameConfig.DATASTORE.MaxRetries do
		local ok, err = pcall(function()
			ds:UpdateAsync(keyFor(userId), function(_oldValue: any)
				return data
			end)
		end)
		if ok then
			dirty[userId] = false
			return true
		end
		warn(("[DataService] Save deneme %d başarısız (%s): %s"):format(attempt, player.Name, tostring(err)))
		task.wait(0.8 * attempt)
	end

	return false
end

function DataService.GetData(player: Player): PlayerData?
	return cache[player.UserId]
end

function DataService.MarkDirty(player: Player)
	if cache[player.UserId] then
		dirty[player.UserId] = true
	end
end

function DataService.SyncAttributes(player: Player)
	local data = cache[player.UserId]
	if not data then
		return
	end
	player:SetAttribute("Mantar", data.Mantar)
	player:SetAttribute("Age", data.Age)
	player:SetAttribute("SelectedRace", data.SelectedRace)
	player:SetAttribute("ActiveTitle", data.ActiveTitle)
end

function DataService.SetAge(player: Player, newAge: number): number
	local clamped = math.max(GameConfig.GROWTH.StartingAge, math.floor(newAge))
	local data = cache[player.UserId]
	if data then
		data.Age = clamped
		dirty[player.UserId] = true
	end
	player:SetAttribute("Age", clamped)
	return clamped
end

function DataService.AddMantar(player: Player, amount: number): number
	local data = cache[player.UserId]
	if not data or amount <= 0 then
		return if data then data.Mantar else 0
	end
	data.Mantar += math.floor(amount)
	dirty[player.UserId] = true
	player:SetAttribute("Mantar", data.Mantar)
	return data.Mantar
end

function DataService.SpendMantar(player: Player, amount: number): boolean
	local data = cache[player.UserId]
	if not data then
		return false
	end
	local cost = math.floor(amount)
	if cost <= 0 or data.Mantar < cost then
		return false
	end
	data.Mantar -= cost
	dirty[player.UserId] = true
	player:SetAttribute("Mantar", data.Mantar)
	return true
end

function DataService.UnlockRace(player: Player, raceId: string): (boolean, string)
	local data = cache[player.UserId]
	local raceDef = Races[raceId]
	if not data or not raceDef then
		return false, "Geçersiz ırk."
	end
	if data.UnlockedRaces[raceId] then
		return true, "Bu ırk zaten açık."
	end
	if not DataService.SpendMantar(player, raceDef.UnlockCost) then
		return false, ("Yetersiz Mantar! Gerekli: %d"):format(raceDef.UnlockCost)
	end
	data.UnlockedRaces[raceId] = true
	dirty[player.UserId] = true
	return true, raceDef.DisplayName .. " açıldı!"
end

function DataService.SelectRace(player: Player, raceId: string): (boolean, string)
	local data = cache[player.UserId]
	local raceDef = Races[raceId]
	if not data or not raceDef then
		return false, "Geçersiz ırk."
	end
	if not data.UnlockedRaces[raceId] then
		return false, "Önce bu ırkı Mantar ile açmalısın."
	end
	data.SelectedRace = raceId
	dirty[player.UserId] = true
	player:SetAttribute("SelectedRace", raceId)
	return true, raceDef.DisplayName .. " seçildi."
end

function DataService.IncrementStat(player: Player, statName: string, delta: number)
	local data = cache[player.UserId]
	if not data then
		return
	end
	local stats: any = data.Stats
	if type(stats[statName]) == "number" then
		stats[statName] += math.floor(delta)
		dirty[player.UserId] = true
	end
end

function DataService.ReleasePlayer(player: Player)
	DataService.SavePlayer(player)
	cache[player.UserId] = nil
	dirty[player.UserId] = nil
end

function DataService.Start()
	if initialized then
		return
	end
	initialized = true

	-- Otomatik kayıt döngüsü
	task.spawn(function()
		while true do
			task.wait(GameConfig.DATASTORE.AutoSaveIntervalSeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				if dirty[player.UserId] then
					DataService.SavePlayer(player)
				end
			end
		end
	end)

	-- Sunucu kapanırken tüm oyuncuları güvenle kaydet
	game:BindToClose(function()
		local pending = 0
		for _, player in ipairs(Players:GetPlayers()) do
			if cache[player.UserId] then
				pending += 1
				task.spawn(function()
					DataService.SavePlayer(player)
					pending -= 1
				end)
			end
		end
		local deadline = os.clock() + 20
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
