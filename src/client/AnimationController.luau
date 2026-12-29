--!strict
-- AnimationController.luau (v0.2)
-- Harici AnimationId gerektirmeyen prosedurel Motor6D / CFrame R15 animasyon sistemi:
-- * Nefes alan idle salinimi
-- * Dinamik kosu/yuruyus kol/bacak sallanisi + one egilme
-- * Ziplama / dusme pozu
-- * 3'lu yakin dovus kombosu (sag kesik, sol capraz, donen bitirici)
-- * Agir saldiri (tepeden vurus)
-- * Dash one atilma, Parry savunma durusu, Yay germe pozu
-- * 4 ozel Irk Yetenegi pozu (SavasNarasi, OfkeAtilisi, RuzgarAdimi, DemirDeri)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local AnimationController = {}

local localPlayer = Players.LocalPlayer
local joints: { [string]: Motor6D } = {}
local baseC0: { [string]: CFrame } = {}
local activeAction: string? = nil
local actionStart = 0
local actionDuration = 0
local comboIndex = 0
local lastAttackTime = 0
local breathPhase = 0
local runPhase = 0
local boundChar: Model? = nil

local function findMotor(character: Model, names: { string }): Motor6D?
	for _, n in ipairs(names) do
		local m = character:FindFirstChild(n, true)
		if m and m:IsA("Motor6D") then
			return m
		end
	end
	return nil
end

local function bindCharacter(character: Model)
	if boundChar == character then
		return
	end
	boundChar = character
	table.clear(joints)
	table.clear(baseC0)

	local map: { [string]: { string } } = {
		Root = { "Root" },
		Waist = { "Waist" },
		Neck = { "Neck" },
		RightShoulder = { "RightShoulder", "Right Shoulder" },
		LeftShoulder = { "LeftShoulder", "Left Shoulder" },
		RightElbow = { "RightElbow" },
		LeftElbow = { "LeftElbow" },
		RightHip = { "RightHip", "Right Hip" },
		LeftHip = { "LeftHip", "Left Hip" },
		RightKnee = { "RightKnee" },
		LeftKnee = { "LeftKnee" },
	}

	for key, names in pairs(map) do
		local m = findMotor(character, names)
		if m then
			joints[key] = m
			baseC0[key] = m.C0
		end
	end
end

local function setOffset(key: string, offset: CFrame, alpha: number)
	local m = joints[key]
	local b = baseC0[key]
	if m and b and m.Parent then
		local target = b * offset
		m.C0 = m.C0:Lerp(target, math.clamp(alpha, 0, 1))
	end
end

function AnimationController.PlayAction(actionName: string, extra: string?)
	local now = os.clock()
	if actionName == "Attack" then
		if now - lastAttackTime > 1.6 then
			comboIndex = 0
		end
		comboIndex = (comboIndex % 3) + 1
		lastAttackTime = now
		activeAction = "Combo" .. tostring(comboIndex)
		actionDuration = if comboIndex == 3 then 0.55 else 0.36
		actionStart = now
	elseif actionName == "Heavy" then
		activeAction = "Heavy"
		actionDuration = 0.62
		actionStart = now
	elseif actionName == "Dash" then
		activeAction = "Dash"
		actionDuration = 0.38
		actionStart = now
	elseif actionName == "Parry" then
		activeAction = "Parry"
		actionDuration = 0.5
		actionStart = now
	elseif actionName == "BowDraw" then
		activeAction = "BowDraw"
		actionDuration = 0.55
		actionStart = now
	elseif actionName == "RaceSkill" then
		activeAction = extra or "SavasNarasi"
		actionDuration = 0.85
		actionStart = now
	end
end

function AnimationController.Init()
	if localPlayer.Character then
		bindCharacter(localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(function(char)
		task.wait(0.25)
		bindCharacter(char)
	end)

	RunService.RenderStepped:Connect(function(dt)
		local char = localPlayer.Character
		if not char then
			return
		end
		if boundChar ~= char then
			bindCharacter(char)
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not hrp then
			return
		end

		local now = os.clock()
		local smooth = math.clamp(dt * 14, 0, 1)

		-- 1. Aksiyon animasyonu (saldiri / dash / parry / irk yetenegi)
		if activeAction and (now - actionStart) < actionDuration then
			local p = (now - actionStart) / actionDuration
			local arc = math.sin(p * math.pi)

			if activeAction == "Combo1" then
				-- Sagdan sola hizli kesik
				setOffset("Waist", CFrame.Angles(0, math.rad(-26 + 58 * p), 0), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(82 * arc), math.rad(-35 + 95 * p), math.rad(-18)), smooth)
				setOffset("RightElbow", CFrame.Angles(math.rad(28 * arc), 0, 0), smooth)
				return
			elseif activeAction == "Combo2" then
				-- Soldan saga capraz kesik
				setOffset("Waist", CFrame.Angles(0, math.rad(28 - 62 * p), 0), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(76 * arc), math.rad(55 - 110 * p), math.rad(22)), smooth)
				setOffset("LeftShoulder", CFrame.Angles(math.rad(32 * arc), math.rad(-20), 0), smooth)
				return
			elseif activeAction == "Combo3" then
				-- Donen bitirici vurus
				setOffset("Root", CFrame.Angles(0, math.rad(360 * p), 0), smooth)
				setOffset("Waist", CFrame.Angles(math.rad(-14 * arc), 0, 0), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(110 * arc), math.rad(35), math.rad(-28)), smooth)
				setOffset("LeftShoulder", CFrame.Angles(math.rad(45 * arc), math.rad(-28), 0), smooth)
				return
			elseif activeAction == "Heavy" then
				-- Tepeden agir indirme
				local swing = if p < 0.45 then (p / 0.45) else (1 - (p - 0.45) / 0.55)
				setOffset("Waist", CFrame.Angles(math.rad(18 * swing - 22 * (1 - swing)), 0, 0), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(155 * swing - 40 * (1 - swing)), 0, 0), smooth)
				setOffset("LeftShoulder", CFrame.Angles(math.rad(145 * swing - 35 * (1 - swing)), 0, 0), smooth)
				return
			elseif activeAction == "Dash" then
				-- One egik atilma
				setOffset("Waist", CFrame.Angles(math.rad(-32 * arc), 0, 0), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(-38 * arc), 0, math.rad(14)), smooth)
				setOffset("LeftShoulder", CFrame.Angles(math.rad(-38 * arc), 0, math.rad(-14)), smooth)
				setOffset("RightHip", CFrame.Angles(math.rad(-28 * arc), 0, 0), smooth)
				setOffset("LeftHip", CFrame.Angles(math.rad(28 * arc), 0, 0), smooth)
				return
			elseif activeAction == "Parry" then
				-- Kalkan / silah savunma durusu
				setOffset("Waist", CFrame.Angles(math.rad(-8), math.rad(-18), 0), smooth)
				setOffset("LeftShoulder", CFrame.Angles(math.rad(86), math.rad(34), math.rad(-12)), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(64), math.rad(-24), math.rad(12)), smooth)
				return
			elseif activeAction == "BowDraw" then
				-- Yay germe pozu
				setOffset("Waist", CFrame.Angles(0, math.rad(28), 0), smooth)
				setOffset("LeftShoulder", CFrame.Angles(math.rad(90), math.rad(10), 0), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(92), math.rad(-32), 0), smooth)
				return
			elseif activeAction == "SavasNarasi" then
				-- Insan: iki kol havada nara
				setOffset("Waist", CFrame.Angles(math.rad(16 * arc), 0, 0), smooth)
				setOffset("Neck", CFrame.Angles(math.rad(20 * arc), 0, 0), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(155 * arc), 0, math.rad(28 * arc)), smooth)
				setOffset("LeftShoulder", CFrame.Angles(math.rad(155 * arc), 0, math.rad(-28 * arc)), smooth)
				return
			elseif activeAction == "OfkeAtilisi" then
				-- Ork: one egik hucum
				setOffset("Waist", CFrame.Angles(math.rad(-36 * arc), 0, 0), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(98 * arc), 0, math.rad(-18)), smooth)
				setOffset("LeftShoulder", CFrame.Angles(math.rad(-42 * arc), 0, math.rad(18)), smooth)
				return
			elseif activeAction == "RuzgarAdimi" then
				-- Elf: cevik donus
				setOffset("Root", CFrame.Angles(0, math.rad(360 * p), 0), smooth)
				setOffset("Waist", CFrame.Angles(math.rad(-20 * arc), 0, 0), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(-26 * arc), 0, math.rad(36 * arc)), smooth)
				setOffset("LeftShoulder", CFrame.Angles(math.rad(-26 * arc), 0, math.rad(-36 * arc)), smooth)
				return
			elseif activeAction == "DemirDeri" then
				-- Cuce: saglam zirh durusu
				setOffset("Waist", CFrame.Angles(math.rad(-12 * arc), 0, 0), smooth)
				setOffset("RightShoulder", CFrame.Angles(math.rad(68 * arc), math.rad(-36), 0), smooth)
				setOffset("LeftShoulder", CFrame.Angles(math.rad(68 * arc), math.rad(36), 0), smooth)
				setOffset("RightKnee", CFrame.Angles(math.rad(22 * arc), 0, 0), smooth)
				setOffset("LeftKnee", CFrame.Angles(math.rad(22 * arc), 0, 0), smooth)
				return
			end
		else
			activeAction = nil
		end

		-- 2. Temel hareket animasyonu (idle / run / jump)
		local vel = hrp.AssemblyLinearVelocity
		local horizSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
		local state = hum:GetState()

		if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
			setOffset("Waist", CFrame.Angles(math.rad(-12), 0, 0), smooth)
			setOffset("RightShoulder", CFrame.Angles(math.rad(36), 0, math.rad(18)), smooth)
			setOffset("LeftShoulder", CFrame.Angles(math.rad(36), 0, math.rad(-18)), smooth)
			setOffset("RightHip", CFrame.Angles(math.rad(24), 0, 0), smooth)
			setOffset("LeftHip", CFrame.Angles(math.rad(-16), 0, 0), smooth)
		elseif horizSpeed > 1.5 then
			runPhase += dt * math.clamp(horizSpeed * 0.68, 5, 14)
			local swing = math.sin(runPhase)
			local lean = math.clamp(horizSpeed / 22, 0.2, 0.9) * -14
			setOffset("Root", CFrame.new(0, math.abs(math.cos(runPhase)) * 0.14, 0), smooth)
			setOffset("Waist", CFrame.Angles(math.rad(lean), math.rad(swing * 6), 0), smooth)
			setOffset("Neck", CFrame.Angles(math.rad(-lean * 0.5), 0, 0), smooth)
			setOffset("RightShoulder", CFrame.Angles(math.rad(-swing * 38), 0, math.rad(8)), smooth)
			setOffset("LeftShoulder", CFrame.Angles(math.rad(swing * 38), 0, math.rad(-8)), smooth)
			setOffset("RightHip", CFrame.Angles(math.rad(swing * 40), 0, 0), smooth)
			setOffset("LeftHip", CFrame.Angles(math.rad(-swing * 40), 0, 0), smooth)
			setOffset("RightKnee", CFrame.Angles(math.rad(math.max(0, -swing) * 32), 0, 0), smooth)
			setOffset("LeftKnee", CFrame.Angles(math.rad(math.max(0, swing) * 32), 0, 0), smooth)
		else
			breathPhase += dt * 2.2
			local b = math.sin(breathPhase)
			setOffset("Root", CFrame.new(0, b * 0.06, 0), smooth)
			setOffset("Waist", CFrame.Angles(math.rad(b * 2.5), 0, 0), smooth)
			setOffset("Neck", CFrame.Angles(math.rad(-b * 2.0), 0, 0), smooth)
			setOffset("RightShoulder", CFrame.Angles(math.rad(b * 3), 0, math.rad(4 + b * 2)), smooth)
			setOffset("LeftShoulder", CFrame.Angles(math.rad(b * 3), 0, math.rad(-4 - b * 2)), smooth)
			setOffset("RightHip", CFrame.identity, smooth)
			setOffset("LeftHip", CFrame.identity, smooth)
			setOffset("RightKnee", CFrame.identity, smooth)
			setOffset("LeftKnee", CFrame.identity, smooth)
		end
	end)
end

return AnimationController
