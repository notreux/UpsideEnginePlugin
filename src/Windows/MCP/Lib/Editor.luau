-- What every tool needs: the scene that is open, a way to refuse a request, and reading what was asked
local upsideEnginePlugin = script.Parent.Parent.Parent.Parent
local Space = require(upsideEnginePlugin.AppData.Space)
local persistence = require(upsideEnginePlugin.Util.persistence)

local editor = {}

-- Ends the request. The message is for whoever made it, so it says what to do next. It is thrown inside
-- a table to tell it from an error of the plugin itself
function editor.fail(message: string): never
	error({ refusal = message }, 0)
end

-- What a failed request is answered with
function editor.explain(failure: any): string
	if typeof(failure) == "table" and typeof(failure.refusal) == "string" then
		return failure.refusal
	end

	return "The plugin failed while doing it: " .. tostring(failure)
end

function editor.whyNot(): string
	if persistence.isBusy() then
		return "The scenes are being loaded or saved, try again in a moment"
	end

	return (persistence.getEditorName() or "Another user") .. " is editing the scenes, they cannot be changed from here"
end

-- The scene that is open in this session. With toChange, only if this session can change the scenes
function editor.getScene(toChange: boolean?)
	local scene = Space.CurrentScene
	if scene.Id == nil or typeof(scene.Instance) ~= "Instance" then
		editor.fail("No scene is open. get_scenes lists the scenes and open_scene opens one")
	elseif toChange and not persistence.canEdit() then
		editor.fail(editor.whyNot())
	end

	return scene
end

function editor.text(value: any, what: string): string
	if typeof(value) ~= "string" or value == "" then
		editor.fail(what .. " is missing")
	end

	return value
end

function editor.number(value: any, what: string): number
	if typeof(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
		editor.fail(what .. " has to be a number")
	end

	return value
end

function editor.list(value: any, what: string): { any }
	if typeof(value) ~= "table" or #value == 0 then
		editor.fail(what .. " is empty")
	end

	return value
end

-- The explorer shows the objects of the scene, and it is only drawn again when it is told to
function editor.refresh()
	pcall(function()
		local explorer = require(upsideEnginePlugin.Windows.Explorer) :: any
		explorer:update()
	end)
end

return editor
