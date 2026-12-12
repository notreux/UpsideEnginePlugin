local upsideEnginePlugin = script.Parent.Parent
local studioComponents = require(upsideEnginePlugin.DevPackages.StudioComponents)
local roact = require(upsideEnginePlugin.DevPackages.Roact)
local window = require(upsideEnginePlugin.Classes.Window)

local editor = require(script.Lib.Editor)
local Poller = require(script.Poller)
local Types = require(script.Types)

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local HttpService = game:GetService("HttpService")

-- Whether the connection is on is remembered here, for every place: a plugin that asks a server of
-- this computer without being told to is not what anybody expects of it
local SETTING = "UpsideEngineMCPEnabled"

local tools: { [string]: Types.Tool } = {}
for _, module in script.Tools:GetChildren() do
	if module:IsA("ModuleScript") then
		local tool = require(module) :: Types.Tool
		tools[tool.name] = tool
	end
end

local mcpWindow = window.new("MCP")
mcpWindow.windowSize = Vector2.new(280, 190)

-- The last request and how it went, shown in the window
mcpWindow.lastRequest = nil :: { name: string, isDone: boolean, at: number }?

-- The plugin of Studio, which keeps the settings. There is none until start is called
local studioPlugin = nil

-- "PlaceTiles" is "place_tiles" for whoever uses the server
local function toShownName(name: string): string
	return (name:gsub("(%l)(%u)", "%1_%2"):lower())
end

-- What a tool that changes the scene does is one step of the undo history. Studio gives no recording
-- when another one is going on, and then its changes are part of that one
local function beginRecording(name: string): string?
	local sucess, recording = pcall(function()
		return ChangeHistoryService:TryBeginRecording("UpsideEngineMCP", "Upside Engine MCP: " .. name)
	end)

	return if sucess then recording else nil
end

local function finishRecording(recording: string?)
	if recording then
		pcall(function()
			ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
		end)
	end
end

-- Does what the server asked and gives what to answer. A message that cannot be read has no answer:
-- there is no telling who asked
local function handle(message: string): Poller.Reply?
	local decoded, body = pcall(HttpService.JSONDecode, HttpService, message)
	if not decoded or typeof(body) ~= "table" or typeof(body.id) ~= "string" then
		return nil
	end

	local name, args = nil, nil
	if typeof(body.args) == "table" then
		name, args = next(body.args)
	end

	local tool = if typeof(name) == "string" then tools[name] else nil
	if not tool then
		return {
			id = body.id,
			response = ("This version of the Upside Engine plugin does not know how to do %s. It is updated from Manage Plugins in Roblox Studio"):format(
				if typeof(name) == "string" then toShownName(name) else "that"
			),
			error = true,
		}
	end

	local recording = if tool.changes then beginRecording(toShownName(tool.name)) else nil
	local sucess, result = pcall(tool.run, if typeof(args) == "table" then args else {})
	finishRecording(recording)

	local response
	if not sucess then
		response = editor.explain(result)
	elseif typeof(result) == "string" then
		response = result
	else
		sucess, response = pcall(HttpService.JSONEncode, HttpService, result)
		if not sucess then
			response = "The plugin could not write its answer: " .. tostring(response)
		end
	end

	mcpWindow.lastRequest = { name = toShownName(tool.name), isDone = sucess, at = os.time() }
	mcpWindow:update()

	return { id = body.id, response = response, error = if sucess then nil else true }
end

local poller = Poller.new(handle, function()
	mcpWindow:update()
end)

-- For the tests: what a request is answered with, without a server
mcpWindow.handle = handle
mcpWindow.poller = poller

function mcpWindow.isEnabled(): boolean
	return poller:isRunning()
end

local function setEnabled(isEnabled: boolean, remember: boolean)
	if isEnabled then
		poller:start()
	else
		poller:stop()
	end

	if remember and studioPlugin then
		pcall(function()
			studioPlugin:SetSetting(SETTING, isEnabled)
		end)
	end

	mcpWindow:update()
end

-- Called when the plugin starts. The connection is off until the user turns it on, and it is then on
-- every time until they turn it off
function mcpWindow.start(plugin)
	studioPlugin = plugin

	local sucess, isEnabled = pcall(function()
		return plugin:GetSetting(SETTING)
	end)

	setEnabled(sucess and isEnabled == true, false)
end

-- Called when the plugin is unloaded. What the user chose stays as it is
function mcpWindow.stop()
	setEnabled(false, false)
end

local function onToggle()
	setEnabled(not mcpWindow.isEnabled(), true)
end

local function getStatus(): (string, Enum.StudioStyleGuideColor)
	if not mcpWindow.isEnabled() then
		return "Off. Turn it on to let an MCP client, such as Claude or Cursor, read and edit the scene that is open.",
			Enum.StudioStyleGuideColor.DimmedText
	elseif poller.isConnected then
		return "Connected to the MCP server.", Enum.StudioStyleGuideColor.MainText
	end

	return "Waiting for the MCP server, version 1.1.0 or newer. It runs while your MCP client is open, and Studio may ask you to let the plugin reach localhost.",
		Enum.StudioStyleGuideColor.WarningText
end

function mcpWindow:create()
	local isEnabled = mcpWindow.isEnabled()
	local status, statusColor = getStatus()

	local last = self.lastRequest
	local lastText = if last
		then ("Last request: %s, %s at %s"):format(
			last.name,
			if last.isDone then "done" else "refused",
			os.date("%H:%M:%S", last.at)
		)
		else ""

	return {
		toolbar = {},
		content = {
			MCPStatusButton = roact.createElement(studioComponents.Button, {
				Text = if isEnabled then "Disable" else "Enable",
				TextScaled = true,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(200, 40),
				Position = UDim2.new(0.5, 0, 0, 30),
				OnActivated = onToggle,
			}, {
				Corner = roact.createElement("UICorner", {
					CornerRadius = UDim.new(0, 8),
				}),
			}),
			MCPStatus = roact.createElement(studioComponents.Label, {
				Text = status,
				TextWrapped = true,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextColorStyle = statusColor,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.new(1, -20, 0, 70),
				Position = UDim2.new(0.5, 0, 0, 80),
			}),
			MCPLastRequest = roact.createElement(studioComponents.Label, {
				Text = lastText,
				TextWrapped = true,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextColorStyle = Enum.StudioStyleGuideColor.DimmedText,
				AnchorPoint = Vector2.new(0.5, 1),
				Size = UDim2.new(1, -20, 0, 30),
				Position = UDim2.new(0.5, 0, 1, -5),
			}),
		},
	}
end

return mcpWindow
