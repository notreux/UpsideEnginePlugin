local uePlugin = script.Parent.Parent
local windows = uePlugin.Windows

local packages = uePlugin.DevPackages
local appData = uePlugin.AppData

local roact = require(packages.Roact)
local buttons = require(appData.Toolbar)
local upsideEngine = require(uePlugin.DevPackages.UpsideEngine)

local heartbeat = require(uePlugin.Runtime.Stepped)()
local space = require(uePlugin.AppData.Space)

local coreGui = game:GetService("CoreGui")
local pluginSupportService = upsideEngine.GetService("PluginSupportService")

local function autoSave(state)
	while task.wait(1) and state.working do
		pluginSupportService:SavePluginContent(space.Scenes)
	end
end

return function(plugin)
	local toolbar = plugin:CreateToolbar("Upside Engine Plugin")
	local handlers = {}

	for name, data in pairs(buttons) do
		local button = toolbar:CreateButton(name, data.description, data.icon)
		name = table.concat(name:split(" "))

		local window = windows:FindFirstChild(name)
		if not window then
			continue
		end

		window = require(window)

		local handler = roact.mount(window:render(window.enabled))
		table.insert(handlers, handler)

		window.onUpdate:Connect(function()
			--pcall(function()
			roact.update(handler, window:render(window.enabled))
			--end)
		end)

		button.Click:Connect(function()
			roact.update(handler, window:render(not window.enabled))
		end)
	end

	local autoSaveState = { working = true }
	task.spawn(autoSave, autoSaveState)

	plugin.Unloading:Connect(function()
		autoSaveState.working = false
		heartbeat:Disconnect()

		local tileScreen = coreGui:FindFirstChild("TileScreen")
		if tileScreen then
			tileScreen:Destroy()
		end

		for _, handler in ipairs(handlers) do
			roact.unmount(handler)
		end
	end)
end
