--!strict
-- CraftingBuildService.luau
-- Sunucu doğrulamalı 3 kademeli üretim (Envanter -> Çalışma Masası -> Demirci Ocağı/Mantar Sunağı)
-- ve ızgaraya oturan (grid-snapped) blueprint yerleştirme + kademeli çekiçle tamamlama.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Races = require(Shared:WaitForChild("Races"))
local CraftingRecipes = require(Shared:WaitForChild("CraftingRecipes"))
local Blueprints = require(Shared:WaitForChild("Blueprints"))

local CraftingBuildService = {}

local clanService: any = nil
local combatService: any = nil
local dataService: any = nil
local worldBuilder: any = nil

local playerBuildCount: { [number]: number } = {}
local clanBuildCount: { [string]: number } = {}

function CraftingBuildService.SetDependencies(deps: {
	ClanService: any,
	CombatService: any,
	DataService: any,
	WorldBuilder: any,
})
	clanService = deps.ClanService
	combatService = deps.CombatService
	dataService = deps.DataService
	worldBuilder = deps.WorldBuilder
end

local function snapToGrid(pos: Vector3): Vector3
	local g = GameConfig.WORLD.GridSize
	return Vector3.new(
		math.floor((pos.X / g) + 0.5) * g,
		6,
		math.floor((pos.Z / g) + 0.5) * g
	)
end

function CraftingBuildService.HandleCraft(player: Player, recipeId: string): (boolean, string)
	local recipe = CraftingRecipes[recipeId]
	if not recipe then
		return false, "Tarif bulunamadı."
	end
	local clan = clanService.GetPlayerClan(player)
	if not clan then
		return false, "Üretim için önce bir klan kur veya katıl."
	end
	if clan.Era < recipe.RequiredEra then
		local eraName = GameConfig.ERAS[recipe.RequiredEra].DisplayName
		return false, ("Bu tarif %s gerektirir."):format(eraName)
	end
	if not clanService.SpendResources(clan.Id, recipe.Ingredients) then
		return false, "Yetersiz klan kaynağı."
	end

	if recipe.Category == "Weapon" and recipe.WeaponId then
		combatService.SetWeapon(player, recipe.WeaponId)
		return true, ("%s üretildi ve kuşanıldı!"):format(recipe.DisplayName)
	elseif recipe.Category == "Resource" then
		clanService.AddResources(clan.Id, recipe.Outputs)
		return true, ("%s üretildi."):format(recipe.DisplayName)
	elseif recipe.Category == "Consumable" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and recipe.Id == "MantarMerhemi" then
			hum.Health = math.min(hum.MaxHealth, hum.Health + 35)
		end
		return true, ("%s üretildi ve kullanıldı!"):format(recipe.DisplayName)
	end

	return true, ("%s üretildi."):format(recipe.DisplayName)
end

function CraftingBuildService.HandlePlaceBlueprint(player: Player, blueprintId: string, rawPos: Vector3, rotationY: number): (boolean, string)
	if player:GetAttribute("InMenu") == true or player:GetAttribute("InSafeZone") == true then
		return false, "Menüde veya Güvenli Bölge içinde yapı kurulamaz."
	end
	local bp = Blueprints[blueprintId]
	if not bp then
		return false, "Geçersiz yapı planı."
	end
	local clan = clanService.GetPlayerClan(player)
	if not clan then
		return false, "Yapı kurmak için bir klanda olmalısın."
	end
	if clan.Era < bp.RequiredEra then
		return false, ("Bu yapı %s gerektirir."):format(GameConfig.ERAS[bp.RequiredEra].DisplayName)
	end

	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return false, "Karakter hazır değil."
	end

	local snapped = snapToGrid(rawPos)
	if (snapped - hrp.Position).Magnitude > GameConfig.WORLD.MaxBuildDistance then
		return false, "Hedef çok uzak."
	end
	if (snapped - GameConfig.WORLD.SafeZoneCenter).Magnitude < GameConfig.WORLD.SafeZoneRadius + 6 then
		return false, "Güvenli Bölge yakınına yapı kurulamaz."
	end

	local pCount = playerBuildCount[player.UserId] or 0
	local cCount = clanBuildCount[clan.Id] or 0
	if pCount >= GameConfig.BUILD_LIMITS.MaxStructuresPerPlayer then
		return false, "Kişisel yapı limitine ulaştın."
	end
	if cCount >= GameConfig.BUILD_LIMITS.MaxStructuresPerClan then
		return false, "Klan yapı limitine ulaşıldı."
	end

	if not clanService.SpendResources(clan.Id, bp.Cost) then
		return false, "Yetersiz klan kaynağı."
	end

	local builtFolder = worldBuilder.GetBuiltFolder()
	local targetCF = CFrame.new(snapped) * CFrame.Angles(0, math.rad(rotationY or 0), 0)

	local model: Model
	if bp.IsTownHall then
		model = worldBuilder.BuildTownHallPrefab(clan.Era, targetCF, clan.Id, clan.Color)
		clanService.SetTownHallModel(clan.Id, model)
	else
		model = Instance.new("Model")
		model.Name = blueprintId
		model:SetAttribute("ClanId", clan.Id)
		model:SetAttribute("OwnerUserId", player.UserId)
		model:SetAttribute("BlueprintId", blueprintId)
		model:SetAttribute("MaxHealth", bp.MaxHealth)
		model:SetAttribute("Health", math.floor(bp.MaxHealth * 0.25))
		model:SetAttribute("BuildProgress", 25)

		local part = Instance.new("Part")
		part.Name = "Govde"
		part.Size = bp.Size
		part.CFrame = targetCF * CFrame.new(0, bp.Size.Y / 2, 0)
		part.Color = bp.Color
		part.Material = bp.Material
		part.Transparency = 0.45 -- İnşa halinde yarı saydam
		part.Anchored = true
		part.CanCollide = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model

		-- Kademeli çekiçle tamamlama Prompt'u
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "BuildHammerPrompt"
		prompt.ActionText = "Çekiçle İnşa Et (%25)"
		prompt.ObjectText = bp.DisplayName
		prompt.HoldDuration = 0.35
		prompt.MaxActivationDistance = 14
		prompt.Parent = part

		prompt.Triggered:Connect(function(builder: Player)
			local bClan = clanService.GetPlayerClanId(builder)
			if bClan ~= clan.Id then
				return
			end
			local progress = (model:GetAttribute("BuildProgress") :: number?) or 0
			if progress >= 100 then
				return
			end
			local race = Races[(builder:GetAttribute("SelectedRace") :: string?) or "Insan"] or Races.Insan
			local add = GameConfig.BUILD_LIMITS.HammerProgressPerHit * race.BuildSpeedMultiplier
			local newProgress = math.min(100, math.floor(progress + add))
			model:SetAttribute("BuildProgress", newProgress)
			model:SetAttribute("Health", math.floor(bp.MaxHealth * (newProgress / 100)))
			part.Transparency = 0.45 * (1 - newProgress / 100)
			if newProgress >= 100 then
				part.Transparency = 0
				prompt:Destroy()
			else
				prompt.ActionText = ("Çekiçle İnşa Et (%%%d)"):format(newProgress)
			end
		end)

		model.PrimaryPart = part
		model.Parent = builtFolder
	end

	model.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			playerBuildCount[player.UserId] = math.max(0, (playerBuildCount[player.UserId] or 1) - 1)
			clanBuildCount[clan.Id] = math.max(0, (clanBuildCount[clan.Id] or 1) - 1)
		end
	end)

	playerBuildCount[player.UserId] = pCount + 1
	clanBuildCount[clan.Id] = cCount + 1
	if dataService then
		dataService.IncrementStat(player, "StructuresBuilt", 1)
	end
	return true, ("%s yerleştirildi! Çekiçle tamamla."):format(bp.DisplayName)
end

function CraftingBuildService.UpgradeClanTownHall(clan: any)
	local oldModel = clan.TownHallModel :: Model?
	if oldModel and oldModel.PrimaryPart then
		local pos = oldModel.PrimaryPart.Position
		local groundCF = CFrame.new(pos.X, 6, pos.Z)
		oldModel:Destroy()
		local newModel = worldBuilder.BuildTownHallPrefab(clan.Era, groundCF, clan.Id, clan.Color)
		clanService.SetTownHallModel(clan.Id, newModel)
	end
end

function CraftingBuildService.CleanupPlayer(player: Player)
	playerBuildCount[player.UserId] = nil
end

return CraftingBuildService
