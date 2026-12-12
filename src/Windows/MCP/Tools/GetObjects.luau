local Main = script.Parent.Parent
local editor = require(Main.Lib.Editor)
local objects = require(Main.Lib.Objects)
local Types = require(Main.Types)

local function getObjects(args)
	local scene = editor.getScene()

	local found = {}
	for _, reference in editor.list(args.objects, "objects") do
		table.insert(found, objects.detail(objects.find(scene, reference)))
	end

	return { objects = found }
end

return {
	name = "GetObjects",
	changes = false,
	run = getObjects,
} :: Types.Tool
