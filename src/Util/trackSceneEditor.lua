local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local space = require(script.Parent.Parent.AppData.Space)

local function trackSceneEditor()
	local sceneEditor = ReplicatedStorage:GetAttribute("SceneEditor")
	local playerCount = #Players:GetChildren()
	local noSelectedScene = space.CurrentScene.Id == nil

	if
		sceneEditor ~= "none"
		and sceneEditor ~= space.EditorId
		and noSelectedScene
		and playerCount == 1
	then
		print("FIXING SCENE EDITOR")
		ReplicatedStorage:SetAttribute("SceneEditor", "none")
	end
end

return trackSceneEditor
