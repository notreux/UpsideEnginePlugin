local packages = script.Parent.Parent.DevPackages
local components = script.Parent.Parent.Components
local appData = script.Parent.Parent.AppData
local classes = script.Parent.Parent.Classes
local util = script.Parent.Parent.Util

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)
local upsideEngine = require(packages.upsideengine)

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local sceneManagerService = upsideEngine.GetService("SceneManager")
local pluginSupportService = upsideEngine.GetService("PluginSupportService")

local upsideEngineDB = game:GetService("ReplicatedStorage"):GetAttribute("UpsideEngineDB")
local starterGui = game:GetService("StarterGui")
local soundService = game:GetService("SoundService")
local replicateScenes = require(util.replicateScenes)
local trackSceneEditor = require(util.trackSceneEditor)

local store = require(classes.Store)
local window = require(classes.Window)
local sceneObject = require(components.Scene)

local sceneManager = window.new("Scene Manager")
local space = require(appData.Space)

local sceneStorage = game.ServerStorage:FindFirstChild("Scenes")
local scenes = {}

if sceneStorage and #Players:GetPlayers() <= 1 then
	sceneStorage:ClearAllChildren()
end

local function createScene(data)
	local sceneStore = store.new()
	local scene = roact.createElement(sceneObject, {
		store = sceneStore,
		data = data,
		onDelete = function()
			scenes[sceneStore.id] = nil
			sceneManager:update()
		end,
	})

	scenes[sceneStore.id] = scene
end

function loadScenes()
	local sceneEditor = ReplicatedStorage:GetAttribute("SceneEditor")
	if sceneEditor ~= "none" or not upsideEngineDB then
		return
	end

	scenes = {}
	for index, scene in sceneManagerService.Scenes do
		sceneManagerService.Scenes[index] = nil
		scene.Instance.Parent = nil
	end

	for _, scene in HttpService:JSONDecode(upsideEngineDB) do
		local screenGui = starterGui:FindFirstChild(scene.Name)
		local soundGroup = soundService:FindFirstChild(scene.Name)

		if screenGui then
			screenGui:Destroy()
		end
		if soundGroup then
			soundGroup:Destroy()
		end
	end

	pluginSupportService:LoadPluginContent()
	space.Scenes = sceneManagerService.Scenes

	for _, scene in space.Scenes do
		local sceneParent = scene.Instance
		createScene(scene)

		sceneParent.Name = scene.Name
		sceneParent.Parent = sceneStorage
		sceneParent.Lighting.Visible = false
	end
end

local function onNewScene()
	local sceneEditor = ReplicatedStorage:GetAttribute("SceneEditor")
	if sceneEditor ~= "none" and sceneEditor ~= space.EditorId then
		return
	end

	createScene()
	sceneManager:update()
	replicateScenes()
end

function sceneManager:create()
	local sceneEditor = ReplicatedStorage:GetAttribute("SceneEditor")
	return {
		toolbar = {
			roact.createElement(studioComponents.Button, {
				Text = "New Scene",
				BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(110, 25),
				OnActivated = onNewScene,
			}),
		},
		content = {
			if sceneEditor == "none" or sceneEditor == space.EditorId
				then roact.createElement(studioComponents.ScrollFrame, {
					Size = UDim2.fromScale(0.95, 0.8),
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 40),
					ScrollingDirection = Enum.ScrollingDirection.Y,
					BorderSizePixel = 0,
					Layout = {
						ClassName = "UIGridLayout",
						CellPadding = UDim2.fromOffset(5, 5),
						CellSize = UDim2.fromOffset(110, 110),
					},
				}, scenes)
				else roact.createElement(studioComponents.Label, {
					Text = "Another user is editing the scenes now. You can still edit the current scene by changing an object's attributes in Roblox Explorer.",
					Size = UDim2.fromScale(1, 1),
					TextWrapped = true,
				}),
		},
	}
end

if ReplicatedStorage:GetAttribute("SceneEditor") == nil then
	ReplicatedStorage:SetAttribute("SceneEditor", "none")
end

trackSceneEditor()
loadScenes()
sceneManager.editorConnection = ReplicatedStorage:GetAttributeChangedSignal("SceneEditor"):Connect(function()
	local sceneEditor = ReplicatedStorage:GetAttribute("SceneEditor")
	local lastEditor = space.LastEditorId

	if (sceneEditor == "none" or sceneEditor ~= space.EditorId) and lastEditor ~= space.EditorId then
		loadScenes()
	end

	space.LastEditorId = sceneEditor
	sceneManager:update()
end)

return sceneManager
