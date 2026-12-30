--!strict
-- init.server.luau (v0.3)
-- Ember Shroom Era: Civilizations — Ana sunucu baslatici.
-- GrowthService (yas/boy buyumesi), CharacterStyler (ozel avatar), VfxEvent, guvenli WorldBuilder & DataService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Races = require(Shared:WaitForChild("Races"))

local DataService = require(script:WaitForChild("DataService"))
local MantarService = require(script:WaitForChild("MantarService"))
local ClanService = require(script:WaitForChild("ClanService"))
local WorldBuilder = require(script:WaitForChild("WorldBuilder"))
local CombatService = require(script:WaitForChild("CombatService"))
local CraftingBuildService = require(script:WaitForChild("CraftingBuildService"))
local CharacterStyler = require(script:WaitForChild("CharacterStyler"))
local GrowthService = require(script:WaitForChild("GrowthService"))

-- 1. Remote klasoru
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
end

local function ensureEvent(name: string): RemoteEvent
	local ev = remotes:FindFirstChild(name) :: RemoteEvent?
	if not ev then
		ev = Instance.new("RemoteEvent")
		ev.Name = name
		ev.Parent = remotes
	end
	return ev
end

local function ensureFunc(name: string): RemoteFunction
	local fn = remotes:FindFirstChild(name) :: RemoteFunction?
	if not fn then
		fn = Instance.new("RemoteFunction")
		fn.Name = name
		fn.Parent = remotes
	end
	return fn
end

local notifyRemote = ensureEvent("Notify")
local clanUpdatedRemote = ensureEvent("ClanUpdated")
local setInMenuRemote = ensureEvent("SetInMenu")
local combatAttackRemote = ensureEvent("CombatAttack")
local combatActionRemote = ensureEvent("CombatAction")
local equipWeaponRemote = ensureEvent("EquipWeapon")
local raceSkillRemote = ensureEvent("RaceSkill")
local vfxRemote = ensureEvent("VfxEvent")

local selectRaceFunc = ensureFunc("SelectRace")
local unlockRaceFunc = ensureFunc("UnlockRace")
local clanActionFunc = ensureFunc("ClanAction")
local craftFunc = ensureFunc("CraftRecipe")
local placeBlueprintFunc = ensureFunc("PlaceBlueprint")
local getSnapshotFunc = ensureFunc("GetPlayerSnapshot")

-- 2. Dunya once ve guvenli sekilde olusturulur
local worldOk, worldErr = pcall(function()
	WorldBuilder.Build()
end)
if not worldOk then
	warn("[EmberShroomEra] WorldBuilder.Build hatası:", worldErr)
end

ClanService.SetRemotes(clanUpdatedRemote, notifyRemote)
ClanService.SetEraUpgradeCallback(function(clan)
	CraftingBuildService.UpgradeClanTownHall(clan)
	if clan.TownHallModel and clan.TownHallModel.PrimaryPart then
		vfxRemote:FireAllClients({
			Kind = "EraUp",
			Position = clan.TownHallModel.PrimaryPart.Position,
		})
	end
end)

MantarService.SetDependencies({
	DataService = DataService,
	ClanService = ClanService,
	NotifyRemote = notifyRemote,
})

CombatService.SetDependencies({
	ClanService = ClanService,
	MantarService = MantarService,
	NotifyRemote = notifyRemote,
	VfxRemote = vfxRemote,
})

CraftingBuildService.SetDependencies({
	ClanService = ClanService,
	CombatService = CombatService,
	DataService = DataService,
	WorldBuilder = WorldBuilder,
})

GrowthService.SetDependencies({
	DataService = DataService,
	CharacterStyler = CharacterStyler,
	NotifyRemote = notifyRemote,
	VfxRemote = vfxRemote,
})

pcall(function()
	DataService.Start()
end)
MantarService.Start()
GrowthService.Start()
WorldBuilder.StartCycles(ClanService, MantarService, notifyRemote)

-- 3. Oyuncu giris/cikis
Players.PlayerAdded:Connect(function(player)
	player:SetAttribute("InMenu", true)
	player:SetAttribute("InSafeZone", true)
	player:SetAttribute("ClanId", "")
	player:SetAttribute("ClanName", "Klansız")
	player:SetAttribute("ClanEra", 1)
	player:SetAttribute("EquippedWeapon", "Mizrak")
	player:SetAttribute("Age", GameConfig.GROWTH.StartingAge)
	player:SetAttribute("AgeStage", GrowthService.GetStageLabel(GameConfig.GROWTH.StartingAge))
	player:SetAttribute("HeightScale", GrowthService.GetHeightScale(GameConfig.GROWTH.StartingAge))

	pcall(function()
		DataService.LoadPlayer(player)
	end)
	ClanService.SyncPlayerAttributes(player)
	GrowthService.SyncPlayer(player)

	player.CharacterAdded:Connect(function(char)
		task.defer(function()
			CharacterStyler.ApplyRace(player, char)
			GrowthService.SyncPlayer(player)
			CombatService.SetWeapon(player, CombatService.GetWeapon(player))
		end)
	end)
	if player.Character then
		CharacterStyler.ApplyRace(player, player.Character)
		GrowthService.SyncPlayer(player)
		CombatService.SetWeapon(player, "Mizrak")
	end
	ClanService.BroadcastState()
end)

Players.PlayerRemoving:Connect(function(player)
	MantarService.CleanupPlayer(player)
	ClanService.CleanupPlayer(player)
	CombatService.CleanupPlayer(player)
	CraftingBuildService.CleanupPlayer(player)
	GrowthService.CleanupPlayer(player)
	pcall(function()
		DataService.ReleasePlayer(player)
	end)
end)

-- 4. Kaynak toplama
ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
	if prompt.Name == "BuildHammerPrompt" then
		return
	end
	local obj = prompt.ObjectText
	local race = Races[(player:GetAttribute("SelectedRace") :: string?) or "Insan"] or Races.Insan
	local clan = ClanService.GetPlayerClan(player)

	if obj == "Parlayan Mantar" then
		MantarService.RewardForage(player)
		if clan then
			ClanService.AddResources(clan.Id, { MantarOz = math.ceil(2 * race.MiningMultiplier) })
		end
	elseif obj == "Meşe Ağacı" then
		if clan then
			local amt = math.ceil(6 * race.MiningMultiplier)
			ClanService.AddResources(clan.Id, { Odun = amt })
			notifyRemote:FireClient(player, ("+%d Odun"):format(amt))
		else
			notifyRemote:FireClient(player, "Kaynak toplamak için bir klan kur!")
		end
	elseif obj == "Kaya" then
		if clan then
			local amt = math.ceil(5 * race.MiningMultiplier)
			ClanService.AddResources(clan.Id, { Tas = amt })
			notifyRemote:FireClient(player, ("+%d Taş"):format(amt))
		end
	elseif obj == "Demir Damarı" then
		if clan then
			local amt = math.ceil(3 * race.MiningMultiplier)
			ClanService.AddResources(clan.Id, { Demir = amt })
			notifyRemote:FireClient(player, ("+%d Demir"):format(amt))
		end
	end
end)

-- 5. Remote baglantilari
setInMenuRemote.OnServerEvent:Connect(function(player, inMenu: boolean)
	player:SetAttribute("InMenu", inMenu == true)
end)

combatAttackRemote.OnServerEvent:Connect(function(player, isHeavy: boolean, targetPos: Vector3?)
	CombatService.HandleAttack(player, isHeavy == true, targetPos)
end)

combatActionRemote.OnServerEvent:Connect(function(player, actionName: string)
	if actionName == "Dash" then
		CombatService.HandleDash(player)
	elseif actionName == "Parry" then
		CombatService.HandleParry(player)
	end
end)

equipWeaponRemote.OnServerEvent:Connect(function(player, weaponId: string)
	CombatService.SetWeapon(player, weaponId)
end)

raceSkillRemote.OnServerEvent:Connect(function(player)
	CombatService.HandleRaceSkill(player)
end)

selectRaceFunc.OnServerInvoke = function(player, raceId: string)
	local ok, msg = DataService.SelectRace(player, raceId)
	if ok and player.Character then
		CharacterStyler.ApplyRace(player, player.Character)
		GrowthService.SyncPlayer(player)
		CombatService.AttachWeaponVisual(player, CombatService.GetWeapon(player))
	end
	return { Ok = ok, Message = msg, Data = DataService.GetData(player) }
end

unlockRaceFunc.OnServerInvoke = function(player, raceId: string)
	local ok, msg = DataService.UnlockRace(player, raceId)
	return { Ok = ok, Message = msg, Data = DataService.GetData(player) }
end

clanActionFunc.OnServerInvoke = function(player, action: string, arg: any)
	local ok, msg = false, "Bilinmeyen işlem."
	if action == "Create" then
		ok, msg = ClanService.CreateClan(player, tostring(arg or ""))
	elseif action == "Join" then
		ok, msg = ClanService.JoinClan(player, tostring(arg or ""))
	elseif action == "Leave" then
		ok, msg = ClanService.LeaveClan(player)
	elseif action == "UpgradeEra" then
		ok, msg = ClanService.TryUpgradeEra(player)
	end
	return { Ok = ok, Message = msg }
end

craftFunc.OnServerInvoke = function(player, recipeId: string)
	local ok, msg = CraftingBuildService.HandleCraft(player, tostring(recipeId))
	return { Ok = ok, Message = msg }
end

placeBlueprintFunc.OnServerInvoke = function(player, blueprintId: string, pos: Vector3, rotY: number)
	local ok, msg = CraftingBuildService.HandlePlaceBlueprint(player, tostring(blueprintId), pos, tonumber(rotY) or 0)
	return { Ok = ok, Message = msg }
end

getSnapshotFunc.OnServerInvoke = function(player)
	return DataService.GetData(player)
end

-- 6. SafeZone kontrolu
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, player in ipairs(Players:GetPlayers()) do
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				local dist = (hrp.Position - GameConfig.WORLD.SafeZoneCenter).Magnitude
				player:SetAttribute("InSafeZone", dist <= GameConfig.WORLD.SafeZoneRadius)
			end
		end
	end
end)

print(("[EmberShroomEra] v%s sunucu başlatıldı!"):format(GameConfig.VERSION))
