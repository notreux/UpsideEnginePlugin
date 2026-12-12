local uePlugin = script.Parent.Parent
local windows = uePlugin.Windows

local packages = uePlugin.DevPackages
local appData = uePlugin.AppData

local roact = require(packages.Roact)
local buttons = require(appData.Toolbar)

local heartbeat = require(uePlugin.Runtime.Stepped)()
local persistence = require(uePlugin.Util.persistence)
local tilesData = require(uePlugin.Util.tilesData)

local coreGui = game:GetService("CoreGui")

return function(plugin)
	local toolbar = plugin:CreateToolbar("Upside Engine Plugin")
	local handlers = {}
	local mWindows = {}
	local connections = {}

	for _, window in windows:GetChildren() do
		if not window:IsA("ModuleScript") then
			continue
		end

		local name = window.Name
		window = require(window)

		local handler = roact.mount(window:render())
		handlers[name] = handler
		mWindows[name] = window

		table.insert(
			connections,
			window.onUpdate:Connect(function()
				roact.update(handler, window:render())
			end)
		)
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

	-- The scenes, or who is editing them, changed: every window shows something of that
	table.insert(
		connections,
		persistence.changed:Connect(function()
			for _, window in mWindows do
				window:update()
			end
		end)
	)

	table.insert(
		connections,
		tilesData.changed:Connect(function()
			for _, name in { "TilemapEditor", "TilePalette" } do
				if mWindows[name] then
					mWindows[name]:update()
				end
			end
		end)
	)

	persistence.start()

	-- The connection with the MCP server is only on if the user left it on
	if mWindows.MCP then
		mWindows.MCP.start(plugin)
	end

	plugin.Unloading:Connect(function()
		-- Whatever fails here, the scene that is open has to be stored and given back
		pcall(persistence.stop)
		heartbeat:Disconnect()

		for _, connection in connections do
			connection:Disconnect()
		end

		-- Stops asking the MCP server for requests
		if mWindows.MCP then
			pcall(mWindows.MCP.stop)
		end

		local tileScreen = coreGui:FindFirstChild("TileScreen")
		if tileScreen then
			tileScreen:Destroy()
		end

		for _, handler in pairs(handlers) do
			pcall(roact.unmount, handler)
		end
	end)
end
