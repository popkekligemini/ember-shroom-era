--!strict
-- init.client.luau (v0.2)
-- Ember Shroom Era: Civilizations — Istemci baslatici.

local MenuController = require(script:WaitForChild("MenuController"))
local HudController = require(script:WaitForChild("HudController"))
local BuildPreviewController = require(script:WaitForChild("BuildPreviewController"))
local VfxController = require(script:WaitForChild("VfxController"))
local AnimationController = require(script:WaitForChild("AnimationController"))

AnimationController.Init()
VfxController.Init()
BuildPreviewController.Init()

HudController.Init({
	OnOpenMenu = function()
		HudController.SetVisible(false)
		MenuController.Open()
	end,
	OnSelectBlueprint = function(blueprintId: string?)
		BuildPreviewController.SetBlueprint(blueprintId)
	end,
	OnPlayAnimation = function(actionName: string, extra: string?)
		AnimationController.PlayAction(actionName, extra)
	end,
})

MenuController.Init(function()
	HudController.SetVisible(true)
end)

print("[EmberShroomEra] İstemci v0.2 hazır.")
