-- The scenes of the place, opened and created through what the Scene Manager uses
local upsideEnginePlugin = script.Parent.Parent.Parent.Parent
local Space = require(upsideEnginePlugin.AppData.Space)
local persistence = require(upsideEnginePlugin.Util.persistence)
local editor = require(script.Parent.Editor)

local scenes = {}

function scenes.list()
	local found = {}
	for _, scene in Space.Scenes do
		if typeof(scene) == "table" and scene.Id ~= nil then
			table.insert(found, scene)
		end
	end

	table.sort(found, function(a, b)
		local nameA, nameB = tostring(a.Name), tostring(b.Name)
		return if nameA ~= nameB then nameA < nameB else a.Id < b.Id
	end)

	return found
end

-- By its id, or by its name when only one scene has it
function scenes.find(reference: any)
	editor.text(reference, "scene_name")

	local named, names = {}, {}
	for _, scene in scenes.list() do
		if scene.Id == reference then
			return scene
		elseif scene.Name == reference then
			table.insert(named, scene)
		end

		table.insert(names, tostring(scene.Name))
	end

	if #named == 1 then
		return named[1]
	elseif #named > 1 then
		local ids = {}
		for _, scene in named do
			table.insert(ids, scene.Id)
		end

		return editor.fail(
			('%d scenes are named "%s". Use the id of the one you mean: %s'):format(#named, reference, table.concat(ids, ", "))
		)
	elseif #names == 0 then
		return editor.fail("There are no scenes yet. create_scene makes one")
	end

	return editor.fail(('There is no scene named "%s". The scenes are: %s'):format(reference, table.concat(names, ", ")))
end

-- The plugin tells the user what went wrong in the Scene Manager. The same is told to who asked
local function withReason(message: string, noticeBefore: string?): string
	local notice = persistence.notice
	if typeof(notice) == "string" and notice ~= noticeBefore then
		return message .. ": " .. notice
	end

	return message
end

function scenes.checkEditable()
	if not persistence.canEdit() or persistence.isBusy() then
		editor.fail(editor.whyNot())
	end
end

-- Opens a scene, closing first the one that is open: closing saves it, and it is not closed if it
-- cannot be saved
function scenes.open(scene)
	local id = scene.Id
	if Space.CurrentScene.Id == id then
		return
	end

	scenes.checkEditable()

	local noticeBefore = persistence.notice
	if Space.CurrentScene.Id ~= nil and not persistence.close() then
		editor.fail(withReason("The scene that is open could not be closed, so it is still the open one", noticeBefore))
	end

	noticeBefore = persistence.notice
	if not persistence.open(scene) or Space.CurrentScene.Id ~= id then
		editor.fail(withReason("The scene could not be opened", noticeBefore))
	end
end

function scenes.create(name: string)
	scenes.checkEditable()

	local noticeBefore = persistence.notice
	local scene = persistence.createScene()
	if typeof(scene) ~= "table" or scene.Id == nil then
		return editor.fail(withReason("The scene could not be created", noticeBefore))
	end

	-- Storing the name can load the scenes again, and then the scene is another object with the same id
	local id = scene.Id
	local isStored = persistence.renameScene(scene, name) and persistence.commitName(scene)
	local current = Space.Scenes[id]

	return if typeof(current) == "table" and current.Id == id then current else scene, isStored == true
end

return scenes
