local Main = script.Parent.Parent
local upsideEnginePlugin = Main.Parent.Parent
local Space = require(upsideEnginePlugin.AppData.Space)
local editor = require(Main.Lib.Editor)
local overview = require(Main.Lib.Overview)
local scenes = require(Main.Lib.Scenes)
local Types = require(Main.Types)

local function createScene(args)
	local name = editor.text(args.scene_name, "scene_name")
	for _, scene in scenes.list() do
		if scene.Name == name then
			editor.fail(('There is already a scene named "%s"'):format(name))
		end
	end

	local scene, isNamed = scenes.create(name)
	local id = scene.Id

	local result
	if args.open == false then
		result = { scene_name = scene.Name, scene_id = id, is_open = false }
	else
		scenes.open(scene)
		result = overview(Space.CurrentScene)
	end

	if not isNamed then
		result.note = "The scene was created, but its name could not be stored"
	end

	return result
end

return {
	name = "CreateScene",
	changes = false,
	run = createScene,
} :: Types.Tool
