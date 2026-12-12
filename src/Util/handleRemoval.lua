local uePlugin = script.Parent.Parent
local upsideEngine = require(uePlugin.DevPackages.upsideengine)
local persistence = require(script.Parent.persistence)

local sceneManagerService = upsideEngine.GetService("SceneManager")

-- Called when the instance of an object leaves the scene. Deleting an instance in the Roblox explorer is
-- how an object is deleted, so the object goes with it. But when what went away is the whole scene
-- (its ScreenGui was deleted, an undo took it, another session destroyed it) the objects are kept:
-- destroying them would leave an empty scene to be saved in the place of the real one
local function handleRemoval(object, instance, onDestroyed)
	task.defer(function()
		if rawget(object, "Instance") ~= instance then
			-- The object was destroyed on its own, there is nothing to do
			return
		end

		if object.ClassName == "Scene" then
			return persistence.reportDamage(object)
		end

		local scene = sceneManagerService.Scenes[object.Scene]
		if scene and not persistence.isSceneWhole(scene) then
			return persistence.reportDamage(scene)
		end

		pcall(object.Destroy, object)
		if onDestroyed then
			onDestroyed()
		end
	end)
end

return handleRemoval
