--!strict
-- init.client.luau
-- Ember Shroom Era: Civilizations (v0.1) — İstemci başlatıcı.

local MenuController = require(script:WaitForChild("MenuController"))
local HudController = require(script:WaitForChild("HudController"))
local BuildPreviewController = require(script:WaitForChild("BuildPreviewController"))

BuildPreviewController.Init()

HudController.Init({
	OnOpenMenu = function()
		HudController.SetVisible(false)
		MenuController.Open()
	end,
	OnSelectBlueprint = function(blueprintId: string?)
		BuildPreviewController.SetBlueprint(blueprintId)
	end,
})

MenuController.Init(function()
	HudController.SetVisible(true)
end)

print("[EmberShroomEra] İstemci v0.1 hazır.")
