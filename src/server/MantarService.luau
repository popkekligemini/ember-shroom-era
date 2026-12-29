--!strict
-- MantarService.luau
-- Pasif dakikalık Mantar ödülü: InMenu == true veya InSafeZone == true iken KESİNLİKLE duraklar.
-- Merkez bayrağı kontrol eden klan üyeleri 2x bonus kazanır.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local MantarService = {}

local dataService: any = nil
local clanService: any = nil
local notifyRemote: RemoteEvent? = nil
local flagOwnerClanId: string? = nil
local progressByUser: { [number]: number } = {}
local started = false

function MantarService.SetDependencies(deps: {
	DataService: any,
	ClanService: any,
	NotifyRemote: RemoteEvent?,
})
	dataService = deps.DataService
	clanService = deps.ClanService
	notifyRemote = deps.NotifyRemote
end

function MantarService.SetFlagOwnerClan(clanId: string?)
	flagOwnerClanId = clanId
end

function MantarService.GetFlagOwnerClan(): string?
	return flagOwnerClanId
end

function MantarService.RewardPlayer(player: Player, amount: number, reason: string?)
	if not dataService or amount <= 0 then
		return
	end
	local multiplier = 1
	if flagOwnerClanId and clanService then
		local clanId = clanService.GetPlayerClanId(player)
		if clanId and clanId == flagOwnerClanId then
			multiplier = GameConfig.MANTAR.FlagControlMultiplier
		end
	end

	local finalAmount = math.floor(amount * multiplier)
	dataService.AddMantar(player, finalAmount)

	if notifyRemote and reason then
		local bonusText = if multiplier > 1 then " (2x Bayrak!)" else ""
		notifyRemote:FireClient(player, ("+%d Mantar — %s%s"):format(finalAmount, reason, bonusText))
	end
end

function MantarService.RewardForage(player: Player)
	if dataService then
		dataService.IncrementStat(player, "MantarForaged", 1)
	end
	MantarService.RewardPlayer(player, GameConfig.MANTAR.ForageReward, "Mantar Toplama")
end

function MantarService.RewardKill(player: Player)
	if dataService then
		dataService.IncrementStat(player, "Kills", 1)
	end
	MantarService.RewardPlayer(player, GameConfig.MANTAR.KillReward, "Rakip Alt Edildi")
end

function MantarService.RewardStructureBreak(player: Player)
	if dataService then
		dataService.IncrementStat(player, "StructuresDestroyed", 1)
	end
	MantarService.RewardPlayer(player, GameConfig.MANTAR.StructureBreakReward, "Yapı Yıkıldı")
end

function MantarService.CleanupPlayer(player: Player)
	progressByUser[player.UserId] = nil
end

function MantarService.Start()
	if started then
		return
	end
	started = true

	-- Her 1 saniyede bir aktif oyun süresini ölçer.
	-- Oyuncu Menü'de veya SafeZone'daysa sayaç tamamen duraklar.
	task.spawn(function()
		while true do
			task.wait(1)
			local tickSeconds = GameConfig.MANTAR.TickIntervalSeconds

			for _, player in ipairs(Players:GetPlayers()) do
				local inMenu = player:GetAttribute("InMenu") == true
				local inSafeZone = player:GetAttribute("InSafeZone") == true

				if inMenu or inSafeZone then
					-- Duraklatıldı; ilerleme kaydedilmez.
					continue
				end

				local userId = player.UserId
				local elapsed = (progressByUser[userId] or 0) + 1
				if elapsed >= tickSeconds then
					elapsed -= tickSeconds
					if dataService then
						dataService.IncrementStat(player, "MinutesPlayed", 1)
					end
					MantarService.RewardPlayer(player, GameConfig.MANTAR.PassivePerMinute, "Aktif Oyun")
				end
				progressByUser[userId] = elapsed
			end
		end
	end)
end

return MantarService
