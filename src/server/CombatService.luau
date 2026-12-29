--!strict
-- CombatService.luau
-- 3'lü kombo, ağır saldırı (heavy), dash/parry kancaları, 4 silah tipi (Mızrak, Kılıç+Kalkan, Balta, Yay)
-- ve 4 ırk yeteneği (Savaş Narası, Öfke Atılışı, Rüzgar Adımı, Demir Deri).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Races = require(Shared:WaitForChild("Races"))

local CombatService = {}

local clanService: any = nil
local mantarService: any = nil
local notifyRemote: RemoteEvent? = nil

local lastAttackTime: { [number]: number } = {}
local comboStep: { [number]: number } = {}
local dashCooldownEnd: { [number]: number } = {}
local parryCooldownEnd: { [number]: number } = {}
local parryActiveUntil: { [number]: number } = {}
local skillCooldownEnd: { [number]: number } = {}
local damageBuffUntil: { [number]: number } = {}
local ironSkinUntil: { [number]: number } = {}
local equippedWeapon: { [number]: string } = {}

function CombatService.SetDependencies(deps: {
	ClanService: any,
	MantarService: any,
	NotifyRemote: RemoteEvent?,
})
	clanService = deps.ClanService
	mantarService = deps.MantarService
	notifyRemote = deps.NotifyRemote
end

function CombatService.SetWeapon(player: Player, weaponId: string): boolean
	if not GameConfig.WEAPONS[weaponId] then
		return false
	end
	equippedWeapon[player.UserId] = weaponId
	player:SetAttribute("EquippedWeapon", weaponId)
	return true
end

function CombatService.GetWeapon(player: Player): string
	local wid = equippedWeapon[player.UserId]
	if wid and GameConfig.WEAPONS[wid] then
		return wid
	end
	equippedWeapon[player.UserId] = "Mizrak"
	player:SetAttribute("EquippedWeapon", "Mizrak")
	return "Mizrak"
end

local function applyDamageToPlayer(attacker: Player, victim: Player, rawDamage: number)
	if victim:GetAttribute("InMenu") == true or victim:GetAttribute("InSafeZone") == true then
		return
	end
	if clanService and clanService.AreAllies(attacker, victim) then
		-- Friendly-fire kapalı
		return
	end

	local hum = victim.Character and victim.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end

	local victimRaceId = (victim:GetAttribute("SelectedRace") :: string?) or "Insan"
	local victimRace = Races[victimRaceId] or Races.Insan

	local finalDmg = rawDamage * victimRace.ArmorMultiplier
	local now = os.clock()

	if (parryActiveUntil[victim.UserId] or 0) > now then
		finalDmg *= (1 - GameConfig.COMBAT.ParryDamageReduction)
		if notifyRemote then
			notifyRemote:FireClient(victim, "Saldırı savuşturuldu (Parry)!")
		end
	end
	if (ironSkinUntil[victim.UserId] or 0) > now then
		finalDmg *= 0.45
	end

	hum:TakeDamage(math.max(1, math.floor(finalDmg)))

	if hum.Health <= 0 and mantarService then
		mantarService.RewardKill(attacker)
	end
end

local function damageStructure(attacker: Player, structure: Model, rawDamage: number)
	if not structure:IsA("Model") then
		return
	end
	local ownerClan = structure:GetAttribute("ClanId") :: string?
	local attackerClan = if clanService then clanService.GetPlayerClanId(attacker) else nil
	if ownerClan and attackerClan and ownerClan == attackerClan then
		return -- Kendi klan yapısına hasar verilmez
	end
	local hp = structure:GetAttribute("Health") :: number?
	if not hp or hp <= 0 then
		return
	end

	local newHp = math.max(0, hp - math.floor(rawDamage))
	structure:SetAttribute("Health", newHp)

	if newHp <= 0 then
		structure:Destroy()
		if mantarService then
			mantarService.RewardStructureBreak(attacker)
		end
	end
end

function CombatService.HandleAttack(player: Player, isHeavy: boolean, targetPos: Vector3?)
	if player:GetAttribute("InMenu") == true or player:GetAttribute("InSafeZone") == true then
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end

	local weaponId = CombatService.GetWeapon(player)
	local weapon = GameConfig.WEAPONS[weaponId]
	local now = os.clock()

	local cooldown = if isHeavy then weapon.Cooldown * 1.45 else weapon.Cooldown
	if (lastAttackTime[player.UserId] or 0) + cooldown > now then
		return
	end

	-- 3'lü kombo sayacı
	local prevStep = comboStep[player.UserId] or 0
	if now - (lastAttackTime[player.UserId] or 0) > GameConfig.COMBAT.ComboResetSeconds then
		prevStep = 0
	end
	local nextStep = (prevStep % 3) + 1
	comboStep[player.UserId] = nextStep
	lastAttackTime[player.UserId] = now

	local raceId = (player:GetAttribute("SelectedRace") :: string?) or "Insan"
	local race = Races[raceId] or Races.Insan

	local comboMult = GameConfig.COMBAT.ComboMultipliers[nextStep] or 1.0
	local dmg = weapon.Damage * comboMult
	if isHeavy then
		dmg = weapon.Damage * weapon.HeavyMultiplier
	end
	if weapon.IsRanged and raceId == "Elf" then
		dmg *= 1.2
	end
	if (damageBuffUntil[player.UserId] or 0) > now then
		dmg *= 1.25
	end

	-- Ranged (Yay) veya Melee saldırı kontrolü
	if weapon.IsRanged and targetPos then
		local dir = (targetPos - hrp.Position)
		if dir.Magnitude > 0.1 then
			local unitDir = dir.Unit
			local rayParams = RaycastParams.new()
			rayParams.FilterType = Enum.RaycastFilterType.Exclude
			rayParams.FilterDescendantsInstances = { char }
			local hit = Workspace:Raycast(hrp.Position + Vector3.new(0, 1.5, 0), unitDir * weapon.Range, rayParams)
			if hit and hit.Instance then
				local model = hit.Instance:FindFirstAncestorOfClass("Model")
				if model then
					local victim = Players:GetPlayerFromCharacter(model)
					if victim then
						applyDamageToPlayer(player, victim, dmg)
					elseif model:GetAttribute("Health") ~= nil then
						damageStructure(player, model, dmg * weapon.StructureMultiplier * race.StructureDamageMultiplier)
					end
				end
			end
		end
	else
		-- Yakın dövüş koni/mesafe taraması
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local oHrp = other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if oHrp and (oHrp.Position - hrp.Position).Magnitude <= weapon.Range then
					applyDamageToPlayer(player, other, dmg)
				end
			end
		end

		local builtFolder = Workspace:FindFirstChild("BuiltStructures")
		if builtFolder then
			for _, child in ipairs(builtFolder:GetChildren()) do
				if child:IsA("Model") and child.PrimaryPart then
					if (child.PrimaryPart.Position - hrp.Position).Magnitude <= weapon.Range + 6 then
						damageStructure(player, child, dmg * weapon.StructureMultiplier * race.StructureDamageMultiplier)
					end
				end
			end
		end
	end
end

function CombatService.HandleDash(player: Player)
	local now = os.clock()
	if (dashCooldownEnd[player.UserId] or 0) > now then
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	dashCooldownEnd[player.UserId] = now + GameConfig.COMBAT.DashCooldown
	hrp.AssemblyLinearVelocity = hrp.CFrame.LookVector * GameConfig.COMBAT.DashImpulse + Vector3.new(0, 10, 0)
end

function CombatService.HandleParry(player: Player)
	local now = os.clock()
	if (parryCooldownEnd[player.UserId] or 0) > now then
		return
	end
	parryCooldownEnd[player.UserId] = now + GameConfig.COMBAT.ParryCooldown
	parryActiveUntil[player.UserId] = now + GameConfig.COMBAT.ParryWindowSeconds
end

function CombatService.HandleRaceSkill(player: Player)
	if player:GetAttribute("InMenu") == true then
		return
	end
	local raceId = (player:GetAttribute("SelectedRace") :: string?) or "Insan"
	local race = Races[raceId] or Races.Insan
	local now = os.clock()

	if (skillCooldownEnd[player.UserId] or 0) > now then
		local remain = math.ceil((skillCooldownEnd[player.UserId] or 0) - now)
		if notifyRemote then
			notifyRemote:FireClient(player, ("%s hazır değil (%dsn)."):format(race.SkillName, remain))
		end
		return
	end
	skillCooldownEnd[player.UserId] = now + race.SkillCooldown

	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then
		return
	end

	if race.SkillId == "SavasNarasi" then
		-- İnsan: Yakındaki klan üyelerine hasar ve hız desteği
		for _, other in ipairs(Players:GetPlayers()) do
			if clanService and clanService.AreAllies(player, other) then
				local oHrp = other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local oHum = other.Character and other.Character:FindFirstChildOfClass("Humanoid")
				if oHrp and oHum and (oHrp.Position - hrp.Position).Magnitude <= 35 then
					damageBuffUntil[other.UserId] = now + race.SkillDuration
					local baseSpeed = (Races[(other:GetAttribute("SelectedRace") :: string?) or "Insan"] or Races.Insan).WalkSpeed
					oHum.WalkSpeed = baseSpeed * 1.25
					task.delay(race.SkillDuration, function()
						if oHum.Parent then
							oHum.WalkSpeed = baseSpeed
						end
					end)
				end
			end
		end
		if notifyRemote then
			notifyRemote:FireClient(player, "Savaş Narası! Klanın güçlendi.")
		end
	elseif race.SkillId == "OfkeAtilisi" then
		-- Ork: Sert hücum atışı + çarpma hasarı
		hrp.AssemblyLinearVelocity = hrp.CFrame.LookVector * 85 + Vector3.new(0, 8, 0)
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local oHrp = other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if oHrp and (oHrp.Position - hrp.Position).Magnitude <= 12 then
					applyDamageToPlayer(player, other, 32)
					oHrp.AssemblyLinearVelocity = (oHrp.Position - hrp.Position).Unit * 45 + Vector3.new(0, 18, 0)
				end
			end
		end
		if notifyRemote then
			notifyRemote:FireClient(player, "Öfke Atılışı!")
		end
	elseif race.SkillId == "RuzgarAdimi" then
		-- Elf: Yüksek hız ve çevik kaçış
		local baseSpeed = race.WalkSpeed
		hum.WalkSpeed = baseSpeed * 1.55
		hrp.AssemblyLinearVelocity = hrp.CFrame.LookVector * 55 + Vector3.new(0, 18, 0)
		task.delay(race.SkillDuration, function()
			if hum.Parent then
				hum.WalkSpeed = baseSpeed
			end
		end)
		if notifyRemote then
			notifyRemote:FireClient(player, "Rüzgar Adımı aktif!")
		end
	elseif race.SkillId == "DemirDeri" then
		-- Cüce: Alınan hasarı büyük ölçüde azaltır
		ironSkinUntil[player.UserId] = now + race.SkillDuration
		if notifyRemote then
			notifyRemote:FireClient(player, "Demir Deri aktif! Hasar azaltıldı.")
		end
	end
end

function CombatService.CleanupPlayer(player: Player)
	local uid = player.UserId
	lastAttackTime[uid] = nil
	comboStep[uid] = nil
	dashCooldownEnd[uid] = nil
	parryCooldownEnd[uid] = nil
	parryActiveUntil[uid] = nil
	skillCooldownEnd[uid] = nil
	damageBuffUntil[uid] = nil
	ironSkinUntil[uid] = nil
	equippedWeapon[uid] = nil
end

return CombatService
