--!strict
-- BuildPreviewController.luau
-- Izgaraya oturan (grid-snapped) yeşil/kırmızı hayalet blueprint önizlemesi.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Blueprints = require(Shared:WaitForChild("Blueprints"))

local BuildPreviewController = {}

local localPlayer = Players.LocalPlayer
local activeBlueprintId: string? = nil
local ghostPart: Part? = nil
local rotationY = 0
local lastValid = false
local lastSnappedPos = Vector3.zero
local placeBlueprintFunc: RemoteFunction? = nil

local function snapToGrid(pos: Vector3): Vector3
	local g = GameConfig.WORLD.GridSize
	return Vector3.new(
		math.floor((pos.X / g) + 0.5) * g,
		6,
		math.floor((pos.Z / g) + 0.5) * g
	)
end

local function clearGhost()
	if ghostPart then
		ghostPart:Destroy()
		ghostPart = nil
	end
end

function BuildPreviewController.SetBlueprint(blueprintId: string?)
	clearGhost()
	activeBlueprintId = blueprintId
	rotationY = 0

	if not blueprintId then
		return
	end
	local bp = Blueprints[blueprintId]
	if not bp then
		activeBlueprintId = nil
		return
	end

	local p = Instance.new("Part")
	p.Name = "BlueprintGhost"
	p.Size = bp.Size
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = 0.55
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromRGB(72, 224, 108)
	p.Parent = Workspace
	ghostPart = p
end

function BuildPreviewController.Init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	placeBlueprintFunc = remotes:WaitForChild("PlaceBlueprint") :: RemoteFunction

	RunService.RenderStepped:Connect(function()
		if not activeBlueprintId or not ghostPart then
			return
		end
		local bp = Blueprints[activeBlueprintId]
		local char = localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not bp or not hrp then
			return
		end

		local forwardPos = hrp.Position + hrp.CFrame.LookVector * 14
		local snapped = snapToGrid(forwardPos)
		lastSnappedPos = snapped

		local dist = (snapped - hrp.Position).Magnitude
		local outOfSafeZone = (snapped - GameConfig.WORLD.SafeZoneCenter).Magnitude >= GameConfig.WORLD.SafeZoneRadius + 6
		lastValid = dist <= GameConfig.WORLD.MaxBuildDistance and outOfSafeZone

		ghostPart.CFrame = CFrame.new(snapped + Vector3.new(0, bp.Size.Y / 2, 0)) * CFrame.Angles(0, math.rad(rotationY), 0)
		ghostPart.Color = if lastValid then Color3.fromRGB(72, 224, 108) else Color3.fromRGB(224, 68, 62)
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or not activeBlueprintId then
			return
		end
		if input.KeyCode == Enum.KeyCode.R then
			rotationY = (rotationY + 90) % 360
		elseif input.KeyCode == Enum.KeyCode.E or input.UserInputType == Enum.UserInputType.MouseButton1 then
			if lastValid and placeBlueprintFunc then
				local bpId = activeBlueprintId
				placeBlueprintFunc:InvokeServer(bpId, lastSnappedPos, rotationY)
				BuildPreviewController.SetBlueprint(nil)
			end
		elseif input.KeyCode == Enum.KeyCode.Escape then
			BuildPreviewController.SetBlueprint(nil)
		end
	end)
end

return BuildPreviewController
