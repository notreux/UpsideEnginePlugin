local Main = script.Parent.Parent
local upsideEnginePlugin = Main.Parent.Parent
local Space = require(upsideEnginePlugin.AppData.Space)
local persistence = require(upsideEnginePlugin.Util.persistence)
local editor = require(Main.Lib.Editor)
local scenes = require(Main.Lib.Scenes)
local Types = require(Main.Types)

local function getScenes()
	local openId = Space.CurrentScene.Id
	local openName = nil

	local list = {}
	for _, scene in scenes.list() do
		local isOpen = scene.Id == openId
		if isOpen then
			openName = scene.Name
		end

		table.insert(list, {
			scene_name = scene.Name,
			scene_id = scene.Id,
			is_open = isOpen,
		})
	end

	local canChange = persistence.canEdit() and not persistence.isBusy()
	return {
		-- With several places open in Studio, this tells which one answered
		place = game.Name,
		open_scene = openName,
		scenes = list,
		can_be_changed = canChange,
		why_not = if canChange then nil else editor.whyNot(),
	}
end

return {
	name = "GetScenes",
	changes = false,
	run = getScenes,
} :: Types.Tool
