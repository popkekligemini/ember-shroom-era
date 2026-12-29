--!strict
-- CombatService.luau (v0.2)
-- 3'lu kombo, agir saldiri (heavy), dash/parry kancalari, 4 cok parcali 3D silah modeli
-- (Mizrak, Kilic+Kalkan, Balta, Yay), 4 irk yetenegi ve istemci VFX tetiklemeleri.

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
local vfxRemote: RemoteEvent? = nil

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
	VfxRemote: RemoteEvent?,
})
	clanService = deps.ClanService
	mantarService = deps.MantarService
	notifyRemote = deps.NotifyRemote
	vfxRemote = deps.VfxRemote
end

local function fireVfx(payload: any)
	if vfxRemote then
		vfxRemote:FireAllClients(payload)
	end
end

local function weldPart(folder: Folder, host: BasePart, size: Vector3, offset: CFrame, color: Color3, mat: Enum.Material?)
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.Massless = true
	p.CFrame = host.CFrame * offset
	p.Parent = folder
	local w = Instance.new("WeldConstraint")
	w.Part0 = host
	w.Part1 = p
	w.Parent = p
	return p
end

function CombatService.AttachWeaponVisual(player: Player, weaponId: string)
	local char = player.Character
	if not char then
		return
	end
	local old = char:FindFirstChild("EmberWeaponVisual")
	if old then
		old:Destroy()
	end
	local rightHand = (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")) :: BasePart?
	local leftHand = (char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")) :: BasePart?
	if not rightHand then
		return
	end

	local folder = Instance.new("Folder")
	folder.Name = "EmberWeaponVisual"
	folder.Parent = char

	if weaponId == "Mizrak" then
		weldPart(folder, rightHand, Vector3.new(0.22, 6.2, 0.22), CFrame.new(0, 0.4, -1.6) * CFrame.Angles(math.rad(90), 0, 0), Color3.fromRGB(128, 86, 48), Enum.Material.WoodPlanks)
		weldPart(folder, rightHand, Vector3.new(0.42, 1.25, 0.22), CFrame.new(0, 0.4, -4.8) * CFrame.Angles(math.rad(90), 0, 0), Color3.fromRGB(196, 206, 218), Enum.Material.Metal)
	elseif weaponId == "KilicKalkan" then
		weldPart(folder, rightHand, Vector3.new(0.26, 0.9, 0.26), CFrame.new(0, -0.2, -0.4) * CFrame.Angles(math.rad(90), 0, 0), Color3.fromRGB(98, 66, 38), Enum.Material.WoodPlanks)
		weldPart(folder, rightHand, Vector3.new(1.0, 0.22, 0.34), CFrame.new(0, -0.2, -0.85), Color3.fromRGB(224, 178, 72), Enum.Material.Metal)
		weldPart(folder, rightHand, Vector3.new(0.32, 3.4, 0.14), CFrame.new(0, -0.2, -2.55) * CFrame.Angles(math.rad(90), 0, 0), Color3.fromRGB(204, 212, 224), Enum.Material.Metal)
		if leftHand then
			weldPart(folder, leftHand, Vector3.new(1.8, 2.2, 0.28), CFrame.new(-0.35, 0.1, -0.6), Color3.fromRGB(78, 118, 168), Enum.Material.Metal)
			weldPart(folder, leftHand, Vector3.new(0.55, 0.55, 0.36), CFrame.new(-0.35, 0.1, -0.7), Color3.fromRGB(238, 192, 82), Enum.Material.Metal)
		end
	elseif weaponId == "Balta" then
		weldPart(folder, rightHand, Vector3.new(0.28, 4.4, 0.28), CFrame.new(0, 0.2, -1.3) * CFrame.Angles(math.rad(90), 0, 0), Color3.fromRGB(108, 72, 42), Enum.Material.WoodPlanks)
		weldPart(folder, rightHand, Vector3.new(1.8, 1.35, 0.26), CFrame.new(0, 0.2, -3.1), Color3.fromRGB(132, 138, 148), Enum.Material.Metal)
		weldPart(folder, rightHand, Vector3.new(0.35, 0.9, 0.3), CFrame.new(0, 0.2, -3.1), Color3.fromRGB(224, 178, 72), Enum.Material.Metal)
	elseif weaponId == "Yay" then
		weldPart(folder, rightHand, Vector3.new(0.24, 4.2, 0.32), CFrame.new(0, 0.1, -0.8), Color3.fromRGB(132, 92, 52), Enum.Material.WoodPlanks)
		weldPart(folder, rightHand, Vector3.new(0.08, 4.0, 0.08), CFrame.new(0, 0.1, -0.25), Color3.fromRGB(234, 224, 202), Enum.Material.SmoothPlastic)
	end
end

function CombatService.SetWeapon(player: Player, weaponId: string): boolean
	if not GameConfig.WEAPONS[weaponId] then
		return false
	end
	equippedWeapon[player.UserId] = weaponId
	player:SetAttribute("EquippedWeapon", weaponId)
	CombatService.AttachWeaponVisual(player, weaponId)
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
		return
	end

	local hum = victim.Character and victim.Character:FindFirstChildOfClass("Humanoid")
	local vHrp = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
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

	local dmgInt = math.max(1, math.floor(finalDmg))
	hum:TakeDamage(dmgInt)

	if vHrp then
		fireVfx({
			Kind = "Hit",
			Position = vHrp.Position,
			Amount = dmgInt,
			Color = if dmgInt >= 30 then Color3.fromRGB(255, 118, 62) else Color3.fromRGB(255, 214, 92),
			Shake = dmgInt >= 25,
		})
	end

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
		return
	end
	local hp = structure:GetAttribute("Health") :: number?
	if not hp or hp <= 0 then
		return
	end

	local dmgInt = math.floor(rawDamage)
	local newHp = math.max(0, hp - dmgInt)
	structure:SetAttribute("Health", newHp)
	if structure.PrimaryPart then
		fireVfx({
			Kind = "Hit",
			Position = structure.PrimaryPart.Position,
			Amount = dmgInt,
			Color = Color3.fromRGB(238, 172, 92),
			Shake = false,
		})
	end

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

	if weapon.IsRanged and targetPos then
		local dir = (targetPos - hrp.Position)
		if dir.Magnitude > 0.1 then
			local rayParams = RaycastParams.new()
			rayParams.FilterType = Enum.RaycastFilterType.Exclude
			rayParams.FilterDescendantsInstances = { char }
			local hit = Workspace:Raycast(hrp.Position + Vector3.new(0, 1.5, 0), dir.Unit * weapon.Range, rayParams)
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

	fireVfx({
		Kind = "RaceSkill",
		SkillId = race.SkillId,
		Position = hrp.Position,
	})

	if race.SkillId == "SavasNarasi" then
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
