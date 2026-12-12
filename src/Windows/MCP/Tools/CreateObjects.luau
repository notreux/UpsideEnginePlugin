local Main = script.Parent.Parent
local editor = require(Main.Lib.Editor)
local objects = require(Main.Lib.Objects)
local Types = require(Main.Types)

local MAX_OBJECTS = 200

local function createObjects(args)
	local scene = editor.getScene(true)
	local asked = editor.list(args.objects, "objects")

	if #asked > MAX_OBJECTS then
		editor.fail(("That is %d objects in one request and the most is %d"):format(#asked, MAX_OBJECTS))
	end

	for index, item in asked do
		if typeof(item) ~= "table" or not objects.isCreatable(item.class_name) then
			editor.fail(
				("object %d: class_name has to be one of: %s"):format(index, table.concat(objects.getCreatable(), ", "))
			)
		end
	end

	-- Each object is made and put in the scene before the next one, so that an object can go into an
	-- environment made in the same request. If one of them cannot be what was asked, the ones made
	-- so far are taken out again
	local created, problems = {}, {}
	for index, item in asked do
		local object = objects.new(scene, item.class_name)
		objects.join(scene, object)
		table.insert(created, object)

		local steps, found = objects.plan(scene, object, item, ("object %d"):format(index))
		if #found > 0 then
			problems = found
			break
		end

		for _, step in steps do
			step()
		end
	end

	if #problems > 0 then
		for _, object in created do
			pcall(objects.remove, scene, object)
		end

		editor.refresh()
		editor.fail("Nothing was created. " .. table.concat(problems, ". "))
	end

	editor.refresh()

	return { created = objects.briefs(scene, created) }
end

return {
	name = "CreateObjects",
	changes = true,
	run = createObjects,
} :: Types.Tool
