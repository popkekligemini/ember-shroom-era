--!strict
-- GrowthService.luau (v0.3)
-- Sunucu tarafli yas ve kademeli boy/oran buyumesi servisi.
-- * Oyuncu menude degilken her 200 saniyede +1 yas alir (olumsuz / ust yas siniri yok).
-- * Age, AgeStage ve HeightScale degerlerini player ve character attribute olarak replike eder.
-- * Yeni yas evresine geciste CharacterStyler uzerinden olcegi gunceller ve VFX/bildirim yollar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local GrowthService = {}

local dataService: any = nil
local characterStyler: any = nil
local notifyRemote: RemoteEvent? = nil
local vfxRemote: RemoteEvent? = nil

local elapsedSeconds: { [number]: number } = {}
local started = false

function GrowthService.SetDependencies(deps: {
	DataService: any,
	CharacterStyler: any,
	NotifyRemote: RemoteEvent?,
	VfxRemote: RemoteEvent?,
})
	dataService = deps.DataService
	characterStyler = deps.CharacterStyler
	notifyRemote = deps.NotifyRemote
	vfxRemote = deps.VfxRemote
end

function GrowthService.GetStageLabel(age: number): string
	for _, stage in ipairs(GameConfig.GROWTH.Stages) do
		if age <= stage.MaxAge then
			return stage.Label
		end
	end
	return GameConfig.GROWTH.ElderFallbackLabel or "Bilge"
end

function GrowthService.GetHeightScale(age: number): number
	local cfg = GameConfig.GROWTH
	local span = math.max(1, cfg.AdultAge - cfg.StartingAge)
	local t = math.clamp((age - cfg.StartingAge) / span, 0, 1)
	-- Yumusak ease-out egrisi: genclikte hizli, yetiskinlige dogru dengeli buyume
	local eased = 1 - (1 - t) * (1 - t)
	return cfg.MinHeightScale + (cfg.MaxHeightScale - cfg.MinHeightScale) * eased
end

function GrowthService.GetAge(player: Player): number
	local attr = player:GetAttribute("Age")
	if type(attr) == "number" then
		return math.max(GameConfig.GROWTH.StartingAge, math.floor(attr))
	end
	if dataService then
		local data = dataService.GetData(player)
		if data and type(data.Age) == "number" then
			return math.max(GameConfig.GROWTH.StartingAge, math.floor(data.Age))
		end
	end
	return GameConfig.GROWTH.StartingAge
end

function GrowthService.SyncPlayer(player: Player, ageOverride: number?)
	local age = if ageOverride then math.max(GameConfig.GROWTH.StartingAge, math.floor(ageOverride)) else GrowthService.GetAge(player)
	local stage = GrowthService.GetStageLabel(age)
	local heightScale = GrowthService.GetHeightScale(age)

	player:SetAttribute("Age", age)
	player:SetAttribute("AgeStage", stage)
	player:SetAttribute("HeightScale", math.floor(heightScale * 100 + 0.5) / 100)

	local char = player.Character
	if char then
		char:SetAttribute("Age", age)
		char:SetAttribute("AgeStage", stage)
		char:SetAttribute("HeightScale", math.floor(heightScale * 100 + 0.5) / 100)
		if characterStyler then
			pcall(function()
				characterStyler.ApplyAgeScale(player, char, age, heightScale)
			end)
		end
	end
end

function GrowthService.Start()
	if started then
		return
	end
	started = true

	task.spawn(function()
		while true do
			task.wait(1)
			local tickSec = GameConfig.GROWTH.AgeTickSeconds

			for _, player in ipairs(Players:GetPlayers()) do
				if player:GetAttribute("InMenu") == true then
					continue
				end
				local uid = player.UserId
				local age = GrowthService.GetAge(player)

				local acc = (elapsedSeconds[uid] or 0) + 1
				if acc >= tickSec then
					acc = 0
					local prevStage = GrowthService.GetStageLabel(age)
					local newAge = age + 1
					local newStage = GrowthService.GetStageLabel(newAge)

					if dataService then
						dataService.SetAge(player, newAge)
					end
					GrowthService.SyncPlayer(player, newAge)

					if newStage ~= prevStage then
						if notifyRemote then
							notifyRemote:FireClient(player, ("Büyüdün! %d Yaş (%s)"):format(newAge, newStage))
						end
						local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
						if vfxRemote and hrp then
							vfxRemote:FireAllClients({
								Kind = "AgeUp",
								Position = hrp.Position,
							})
						end
					end
				end
				elapsedSeconds[uid] = acc
			end
		end
	end)
end

function GrowthService.CleanupPlayer(player: Player)
	elapsedSeconds[player.UserId] = nil
end

return GrowthService
