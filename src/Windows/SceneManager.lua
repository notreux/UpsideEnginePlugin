local packages = script.Parent.Parent.DevPackages
local components = script.Parent.Parent.Components
local appData = script.Parent.Parent.AppData
local classes = script.Parent.Parent.Classes

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)
local upsideEngine = require(packages.UpsideEngine)

local HttpService = game:GetService("HttpService")
local sceneManagerService = upsideEngine.GetService("SceneManager")
local pluginSupportService = upsideEngine.GetService("PluginSupportService")

local upsideEngineDB = game:GetService("ReplicatedStorage"):GetAttribute("UpsideEngineDB")
local starterGui = game:GetService("StarterGui")
local soundService = game:GetService("SoundService")

local store = require(classes.Store)
local window = require(classes.Window)
local sceneObject = require(components.Scene)

local sceneManager = window.new("Scene Manager")
local space = require(appData.Space)

local sceneStorage = game.ServerStorage:FindFirstChild("Scenes")
local scenes = {}

if sceneStorage then
	sceneStorage:ClearAllChildren()
end

if upsideEngineDB then
	for _, scene in pairs(HttpService:JSONDecode(upsideEngineDB)) do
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

for _, scene in space.Scenes do
	local sceneParent = scene.Instance
	createScene(scene)

	sceneParent.Name = scene.Name
	sceneParent.Parent = sceneStorage
	sceneParent.Lighting.Visible = false
end

local function onNewScene()
	createScene()
	sceneManager:update()
end

function sceneManager:create()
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
			roact.createElement(studioComponents.ScrollFrame, {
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
			}, scenes),
		},
	}
end

return sceneManager
