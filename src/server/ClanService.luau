--!strict
-- ClanService.luau
-- Her sunucuda sıfırdan başlayan klanlar: oluştur/katıl/ayrıl, friendly-fire kapalı,
-- ortak klan kaynakları ve Çağ 1 -> 2 -> 3 (Taş -> Demir -> Kale) yükseltmesi + otomatik Belediye Binası güncellemesi.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

export type ClanData = {
	Id: string,
	Name: string,
	LeaderUserId: number,
	Era: number,
	Members: { [number]: boolean },
	Resources: { [string]: number },
	TownHallModel: Model?,
	Color: Color3,
}

local ClanService = {}

local clans: { [string]: ClanData } = {}
local playerClan: { [number]: string } = {}
local clanCounter = 0

local clanUpdatedRemote: RemoteEvent? = nil
local notifyRemote: RemoteEvent? = nil
local onEraUpgradedCallback: ((ClanData) -> ())? = nil

local CLAN_COLORS = {
	Color3.fromRGB(72, 134, 198),
	Color3.fromRGB(198, 76, 68),
	Color3.fromRGB(78, 168, 96),
	Color3.fromRGB(224, 168, 62),
	Color3.fromRGB(148, 96, 186),
	Color3.fromRGB(64, 178, 172),
}

function ClanService.SetRemotes(updatedRemote: RemoteEvent, notify: RemoteEvent)
	clanUpdatedRemote = updatedRemote
	notifyRemote = notify
end

function ClanService.SetEraUpgradeCallback(cb: (ClanData) -> ())
	onEraUpgradedCallback = cb
end

local function cloneResources(src: { [string]: number }): { [string]: number }
	local out = {}
	for k, v in pairs(src) do
		out[k] = v
	end
	return out
end

local function countMembers(clan: ClanData): number
	local n = 0
	for _ in pairs(clan.Members) do
		n += 1
	end
	return n
end

local function serializeClan(clan: ClanData)
	local memberList = {}
	for uid in pairs(clan.Members) do
		local p = Players:GetPlayerByUserId(uid)
		table.insert(memberList, {
			UserId = uid,
			Name = if p then p.Name else tostring(uid),
		})
	end
	return {
		Id = clan.Id,
		Name = clan.Name,
		LeaderUserId = clan.LeaderUserId,
		Era = clan.Era,
		EraName = GameConfig.ERAS[clan.Era].DisplayName,
		Members = memberList,
		MemberCount = #memberList,
		Resources = cloneResources(clan.Resources),
	}
end

function ClanService.BroadcastState()
	if not clanUpdatedRemote then
		return
	end
	local allClans = {}
	for _, clan in pairs(clans) do
		table.insert(allClans, serializeClan(clan))
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local cid = playerClan[player.UserId]
		local myClan = if cid then clans[cid] else nil
		clanUpdatedRemote:FireClient(player, {
			MyClan = if myClan then serializeClan(myClan) else nil,
			Clans = allClans,
		})
	end
end

function ClanService.SyncPlayerAttributes(player: Player)
	local cid = playerClan[player.UserId]
	local clan = if cid then clans[cid] else nil
	if clan then
		player:SetAttribute("ClanId", clan.Id)
		player:SetAttribute("ClanName", clan.Name)
		player:SetAttribute("ClanEra", clan.Era)
	else
		player:SetAttribute("ClanId", "")
		player:SetAttribute("ClanName", "Klansız")
		player:SetAttribute("ClanEra", 1)
	end
end

function ClanService.GetPlayerClanId(player: Player): string?
	return playerClan[player.UserId]
end

function ClanService.GetPlayerClan(player: Player): ClanData?
	local cid = playerClan[player.UserId]
	return if cid then clans[cid] else nil
end

function ClanService.GetClanById(clanId: string): ClanData?
	return clans[clanId]
end

function ClanService.AreAllies(playerA: Player, playerB: Player): boolean
	if playerA == playerB then
		return true
	end
	local cidA = playerClan[playerA.UserId]
	local cidB = playerClan[playerB.UserId]
	return cidA ~= nil and cidA == cidB
end

function ClanService.CreateClan(player: Player, rawName: string): (boolean, string)
	if playerClan[player.UserId] then
		return false, "Zaten bir klandasın. Önce ayrıl."
	end
	local trimmed = string.sub((rawName or ""):gsub("^%s+", ""):gsub("%s+$", ""), 1, 20)
	if #trimmed < 2 then
		trimmed = player.Name .. " Klanı"
	end

	clanCounter += 1
	local clanId = "clan_" .. tostring(clanCounter)
	local color = CLAN_COLORS[((clanCounter - 1) % #CLAN_COLORS) + 1]

	local clan: ClanData = {
		Id = clanId,
		Name = trimmed,
		LeaderUserId = player.UserId,
		Era = 1,
		Members = { [player.UserId] = true },
		Resources = cloneResources(GameConfig.STARTING_RESOURCES),
		TownHallModel = nil,
		Color = color,
	}

	clans[clanId] = clan
	playerClan[player.UserId] = clanId
	ClanService.SyncPlayerAttributes(player)
	ClanService.BroadcastState()
	return true, ("'%s' klanı kuruldu!"):format(trimmed)
end

function ClanService.JoinClan(player: Player, clanId: string): (boolean, string)
	if playerClan[player.UserId] then
		return false, "Önce mevcut klanından ayrılmalısın."
	end
	local clan = clans[clanId]
	if not clan then
		return false, "Klan bulunamadı."
	end
	if countMembers(clan) >= GameConfig.BUILD_LIMITS.MaxClanMembers then
		return false, "Bu klan dolu."
	end
	clan.Members[player.UserId] = true
	playerClan[player.UserId] = clan.Id
	ClanService.SyncPlayerAttributes(player)
	ClanService.BroadcastState()
	return true, ("'%s' klanına katıldın."):format(clan.Name)
end

function ClanService.LeaveClan(player: Player): (boolean, string)
	local cid = playerClan[player.UserId]
	if not cid then
		return false, "Herhangi bir klanda değilsin."
	end
	local clan = clans[cid]
	playerClan[player.UserId] = nil

	if clan then
		clan.Members[player.UserId] = nil
		if countMembers(clan) == 0 then
			clans[cid] = nil
		elseif clan.LeaderUserId == player.UserId then
			for nextUid in pairs(clan.Members) do
				clan.LeaderUserId = nextUid
				break
			end
		end
	end

	ClanService.SyncPlayerAttributes(player)
	ClanService.BroadcastState()
	return true, "Klandan ayrıldın."
end

function ClanService.AddResources(clanId: string, additions: { [string]: number })
	local clan = clans[clanId]
	if not clan then
		return
	end
	for resName, amount in pairs(additions) do
		if amount > 0 then
			clan.Resources[resName] = (clan.Resources[resName] or 0) + math.floor(amount)
		end
	end
	ClanService.BroadcastState()
end

function ClanService.HasResources(clanId: string, cost: { [string]: number }): boolean
	local clan = clans[clanId]
	if not clan then
		return false
	end
	for resName, amount in pairs(cost) do
		if (clan.Resources[resName] or 0) < amount then
			return false
		end
	end
	return true
end

function ClanService.SpendResources(clanId: string, cost: { [string]: number }): boolean
	local clan = clans[clanId]
	if not clan or not ClanService.HasResources(clanId, cost) then
		return false
	end
	for resName, amount in pairs(cost) do
		clan.Resources[resName] = (clan.Resources[resName] or 0) - amount
	end
	ClanService.BroadcastState()
	return true
end

function ClanService.SetTownHallModel(clanId: string, model: Model?)
	local clan = clans[clanId]
	if clan then
		clan.TownHallModel = model
	end
end

function ClanService.TryUpgradeEra(player: Player): (boolean, string)
	local clan = ClanService.GetPlayerClan(player)
	if not clan then
		return false, "Çağ atlamak için bir klanda olmalısın."
	end
	if clan.LeaderUserId ~= player.UserId then
		return false, "Yalnızca klan lideri çağ atlatabilir."
	end
	local nextEra = clan.Era + 1
	local nextEraDef = GameConfig.ERAS[nextEra]
	if not nextEraDef then
		return false, "Zaten en yüksek çağdasınız (Kale Çağı)!"
	end
	if not ClanService.SpendResources(clan.Id, nextEraDef.UpgradeCost) then
		return false, "Çağ yükseltmesi için klan kaynakları yetersiz."
	end

	clan.Era = nextEra
	for memberUid in pairs(clan.Members) do
		local mp = Players:GetPlayerByUserId(memberUid)
		if mp then
			mp:SetAttribute("ClanEra", clan.Era)
			if notifyRemote then
				notifyRemote:FireClient(mp, ("Klanın %s seviyesine yükseldi!"):format(nextEraDef.DisplayName))
			end
		end
	end

	if onEraUpgradedCallback then
		onEraUpgradedCallback(clan)
	end
	ClanService.BroadcastState()
	return true, ("Tebrikler! %s açıldı."):format(nextEraDef.DisplayName)
end

function ClanService.CleanupPlayer(player: Player)
	if playerClan[player.UserId] then
		ClanService.LeaveClan(player)
	end
end

return ClanService
