local Main = script.Parent.Parent
local editor = require(Main.Lib.Editor)
local objects = require(Main.Lib.Objects)
local Types = require(Main.Types)

local function updateObjects(args)
	local scene = editor.getScene(true)

	-- Nothing is changed unless everything that was asked can be done
	local changed, steps, problems = {}, {}, {}
	for index, item in editor.list(args.objects, "objects") do
		if typeof(item) ~= "table" then
			editor.fail(("object %d is not an object"):format(index))
		end

		local entry = objects.find(scene, item.object, ("the object of the change %d"):format(index))
		local itemSteps, found = objects.plan(scene, entry.object, item, ('"%s"'):format(tostring(entry.object.Name)))

		table.move(itemSteps, 1, #itemSteps, #steps + 1, steps)
		table.move(found, 1, #found, #problems + 1, problems)
		table.insert(changed, entry.object)
	end

	if #problems > 0 then
		editor.fail("Nothing was changed. " .. table.concat(problems, ". "))
	end

	for _, step in steps do
		step()
	end

	editor.refresh()

	return { updated = objects.briefs(scene, changed) }
end

return {
	name = "UpdateObjects",
	changes = true,
	run = updateObjects,
} :: Types.Tool
