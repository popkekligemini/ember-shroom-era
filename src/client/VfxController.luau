--!strict
-- VfxController.luau (v0.2)
-- Istemci tarafli VFX: ucan hasar sayilari, kivilcim patlamalari, kamera mikro-sarsintisi,
-- irk yetenek auralari (Savas Narasi, Ofke Atilisi, Ruzgar Adimi, Demir Deri) ve Cag atlama kutlamasi.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local VfxController = {}

local function spawnFloatingDamage(pos: Vector3, amount: number, color: Color3)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Position = pos + Vector3.new((math.random() - 0.5) * 1.8, 2.5, (math.random() - 0.5) * 1.8)
	p.Parent = Workspace

	local bb = Instance.new("BillboardGui")
	bb.Adornee = p
	bb.Size = UDim2.fromOffset(72, 28)
	bb.AlwaysOnTop = true
	bb.Parent = p

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.Text = "-" .. tostring(amount)
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.2
	lbl.TextScaled = true
	lbl.Parent = bb

	TweenService:Create(p, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = p.Position + Vector3.new(0, 4.2, 0),
	}):Play()
	TweenService:Create(lbl, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()

	task.delay(0.9, function()
		p:Destroy()
	end)
end

local function spawnRing(pos: Vector3, color: Color3, maxRadius: number, duration: number)
	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 0.25
	ring.Size = Vector3.new(0.4, 2, 2)
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = Workspace

	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.25, maxRadius * 2, maxRadius * 2),
		Transparency = 1,
	}):Play()

	task.delay(duration + 0.05, function()
		ring:Destroy()
	end)
end

local function spawnSparks(pos: Vector3, color: Color3, count: number)
	local host = Instance.new("Part")
	host.Anchored = true
	host.CanCollide = false
	host.Transparency = 1
	host.Size = Vector3.new(0.4, 0.4, 0.4)
	host.Position = pos
	host.Parent = Workspace

	local em = Instance.new("ParticleEmitter")
	em.Color = ColorSequence.new(color, Color3.fromRGB(255, 240, 198))
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	em.Lifetime = NumberRange.new(0.25, 0.55)
	em.Speed = NumberRange.new(8, 18)
	em.SpreadAngle = Vector2.new(180, 180)
	em.LightEmission = 1
	em.Rate = 0
	em.Parent = host
	em:Emit(count)

	task.delay(0.7, function()
		host:Destroy()
	end)
end

local function microShake(intensity: number)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	task.spawn(function()
		for _ = 1, 4 do
			local offset = Vector3.new((math.random() - 0.5) * intensity, (math.random() - 0.5) * intensity, 0)
			cam.CFrame = cam.CFrame * CFrame.new(offset)
			task.wait(0.025)
		end
	end)
end

function VfxController.Init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
	if not remotes then
		return
	end
	local vfxRemote = remotes:WaitForChild("VfxEvent", 10) :: RemoteEvent?
	if not vfxRemote then
		return
	end

	vfxRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		local kind = payload.Kind
		local pos = payload.Position :: Vector3?
		if not pos then
			return
		end

		if kind == "Hit" then
			spawnFloatingDamage(pos, payload.Amount or 0, payload.Color or Color3.fromRGB(255, 214, 92))
			spawnSparks(pos, payload.Color or Color3.fromRGB(255, 192, 86), 10)
			if payload.Shake then
				microShake(0.35)
			end
		elseif kind == "RaceSkill" then
			local skillId = payload.SkillId
			if skillId == "SavasNarasi" then
				spawnRing(pos, Color3.fromRGB(255, 212, 86), 24, 0.75)
				spawnSparks(pos, Color3.fromRGB(255, 224, 118), 24)
			elseif skillId == "OfkeAtilisi" then
				spawnRing(pos, Color3.fromRGB(255, 98, 42), 14, 0.5)
				spawnSparks(pos, Color3.fromRGB(255, 118, 48), 28)
				microShake(0.55)
			elseif skillId == "RuzgarAdimi" then
				spawnRing(pos, Color3.fromRGB(118, 248, 198), 12, 0.55)
				spawnSparks(pos, Color3.fromRGB(178, 255, 224), 18)
			elseif skillId == "DemirDeri" then
				spawnRing(pos, Color3.fromRGB(178, 212, 238), 10, 0.65)
				spawnSparks(pos, Color3.fromRGB(208, 228, 246), 16)
			end
		elseif kind == "EraUp" then
			spawnRing(pos, Color3.fromRGB(255, 214, 78), 32, 1.1)
			spawnSparks(pos + Vector3.new(0, 6, 0), Color3.fromRGB(255, 224, 118), 42)
		end
	end)
end

return VfxController
