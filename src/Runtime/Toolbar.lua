local uePlugin = script.Parent.Parent
local windows = uePlugin.Windows

local packages = uePlugin.DevPackages
local appData = uePlugin.AppData

local roact = require(packages.Roact)
local buttons = require(appData.Toolbar)
local upsideEngine = require(uePlugin.DevPackages.upsideengine)

local heartbeat = require(uePlugin.Runtime.Stepped)()
local space = require(uePlugin.AppData.Space)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local coreGui = game:GetService("CoreGui")
local trackSceneEditor = require(uePlugin.Util.trackSceneEditor)
local SceneManager = require(uePlugin.Windows.SceneManager)
local pluginSupportService = upsideEngine.GetService("PluginSupportService")

local function autoSave(state)
	while task.wait(30) and state.working do
		local sceneEditor = ReplicatedStorage:GetAttribute("SceneEditor")
		local _, hasScenes = next(space.Scenes)
		trackSceneEditor()

		if sceneEditor == "none" or sceneEditor ~= space.EditorId or not hasScenes then
			continue
		end

		pluginSupportService:SavePluginContent(space.Scenes)
	end
end

return function(plugin)
	local toolbar = plugin:CreateToolbar("Upside Engine Plugin")
	local handlers = {}
	local mWindows = {}

	for _, window in windows:GetChildren() do
		local name = window.Name
		window = require(window)

		local handler = roact.mount(window:render())
		handlers[name] = handler
		mWindows[name] = window

		window.onUpdate:Connect(function()
			roact.update(handler, window:render())
		end)
	end

	for name, data in pairs(buttons) do
		local button = toolbar:CreateButton(name, data.description, data.icon)
		name = table.concat(name:split(" "))

		local window = mWindows[name]
		local handler = handlers[name]
		local store = window.store

		store:onChange("enabled"):Connect(function(enabled)
			button:SetActive(enabled)
		end)

		button.Click:Connect(function()
			store:set("enabled", not store:get("enabled"))
			roact.update(handler, window:render())
		end)
	end

	local autoSaveState = { working = true }
	task.spawn(autoSave, autoSaveState)

	plugin.Unloading:Connect(function()
		autoSaveState.working = false
		heartbeat:Disconnect()
		SceneManager.editorConnection:Disconnect()

		local tileScreen = coreGui:FindFirstChild("TileScreen")
		if tileScreen then
			tileScreen:Destroy()
		end

		for _, handler in ipairs(handlers) do
			roact.unmount(handler)
		end
	end)
end
