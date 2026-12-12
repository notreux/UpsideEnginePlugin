local Main = script.Parent.Parent
local upsideEnginePlugin = Main.Parent.Parent
local Space = require(upsideEnginePlugin.AppData.Space)
local overview = require(Main.Lib.Overview)
local scenes = require(Main.Lib.Scenes)
local Types = require(Main.Types)

return {
	name = "OpenScene",

	-- Opening a scene is not something to undo: the plugin marks it in the history by itself
	changes = false,
	run = function(args)
		scenes.open(scenes.find(args.scene_name))
		return overview(Space.CurrentScene)
	end,
} :: Types.Tool
