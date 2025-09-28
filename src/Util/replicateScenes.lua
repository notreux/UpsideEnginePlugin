local ReplicatedStorage = game:GetService("ReplicatedStorage")
local uePlugin = script.Parent.Parent
local upsideEngine = require(uePlugin.DevPackages.upsideengine)
local pluginSupportService = upsideEngine.GetService("PluginSupportService")
local space = require(uePlugin.AppData.Space)

local function replicateScenes()
	task.defer(function()
		pluginSupportService:SavePluginContent(space.Scenes)
		task.wait(0.05)
		local currentEditor = ReplicatedStorage:GetAttribute("SceneEditor")
		if currentEditor == "none" then
			ReplicatedStorage:SetAttribute("SceneEditor", space.EditorId)
			task.wait(0.05)
		end

		ReplicatedStorage:SetAttribute("SceneEditor", "none")
		task.wait()
		ReplicatedStorage:SetAttribute("SceneEditor", currentEditor)
	end)
end

return replicateScenes
