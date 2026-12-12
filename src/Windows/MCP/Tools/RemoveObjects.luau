local Main = script.Parent.Parent
local editor = require(Main.Lib.Editor)
local objects = require(Main.Lib.Objects)
local Types = require(Main.Types)

local function removeObjects(args)
	local scene = editor.getScene(true)

	-- All of them are found first: a name that does not exist refuses the whole request
	local found = {}
	for _, reference in editor.list(args.objects, "objects") do
		local object = objects.find(scene, reference).object
		if not table.find(found, object) then
			table.insert(found, object)
		end
	end

	local removed = 0
	for _, object in found do
		-- An environment that was removed before took this one with it
		if rawget(object, "Id") then
			objects.remove(scene, object)
			removed += 1
		end
	end

	editor.refresh()

	return { removed = removed }
end

return {
	name = "RemoveObjects",
	changes = true,
	run = removeObjects,
} :: Types.Tool
