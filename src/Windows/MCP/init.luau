local upsideEnginePlugin = script.Parent.Parent
local studioComponents = require(upsideEnginePlugin.DevPackages.StudioComponents)
local roact = require(upsideEnginePlugin.DevPackages.Roact)
local window = require(upsideEnginePlugin.Classes.Window)
local MockWebSocketService = require(script.MockWebSocketService)
local Types = require(script.Types)

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local URI = "http://localhost:44756"
local RECEIVE_ENDPOINT = "/request"
local SEND_ENDPOINT = "/response"

if RunService:IsRunning() then
	return
end

local old_warn = warn
local function log(...)
	if false then
		old_warn(...)
	end
end

local function fetchBuiltinTools()
	local tools = {}
	for _, tool in script.Tools:GetChildren() do
		if tool:IsA("ModuleScript") then
			table.insert(tools, require(tool) :: Types.ToolFunction)
		end
	end
	return tools
end

local tools = fetchBuiltinTools()

local function connectWebSocket()
	local client = MockWebSocketService:CreateClient(URI)
	client:SetReceiveEndpoint(RECEIVE_ENDPOINT)
	client:SetSendEndpoint(SEND_ENDPOINT)

	client.Opened:Once(function()
		log("[MCP] Connection opened")
	end)

	client.Closed:Once(function()
		log("[MCP] Connection closed")
	end)

	client.MessageReceived:Connect(function(message)
		log("[MCP] Message received")

		local body = HttpService:JSONDecode(message)
		assert(body and body.id and body.args, "Invalid message received")

		local id: string = body.id
		local responseSent = false
		local function sendResponseOnce(response: string)
			if not responseSent then
				log("[MCP] Sending response:" .. response)
				responseSent = true
				client:Send({
					id = id,
					response = response,
				})
			end
		end

		local args: Types.ToolArgs = body.args
		local recording = ChangeHistoryService:TryBeginRecording("StudioMCP")

		for _, tool in tools do
			local success, response = pcall(tool, args)

			if success and response then
				sendResponseOnce(response)
			elseif not success then
				sendResponseOnce("Error handling request: " .. tostring(response))
			end
		end

		if recording then
			ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
		end
		print(args)
		sendResponseOnce("No tool found to handle request")
		log("[MCP] Successfully handled request")
	end)

	return client
end

local mcpWindow = window.new("MCP")
mcpWindow.client = connectWebSocket() :: MockWebSocketService.MockWebSocketClient?
mcpWindow.windowSize = Vector2.new(250, 150)

function toggleMCP()
	local client = mcpWindow.client
	if client then
		client:Close()
		mcpWindow.client = nil
	else
		mcpWindow.client = connectWebSocket()
	end

	mcpWindow:update()
end

function mcpWindow:create()
	local isOpen = mcpWindow.client ~= nil
	return {
		toolbar = {},
		content = {
			MCPStatusButton = roact.createElement(studioComponents.Button, {
				Text = isOpen and "Disconnect" or "Connect",
				TextScaled = true,
				Size = UDim2.fromOffset(200, 50),
				Position = UDim2.fromScale(0.5, 0.5) - UDim2.fromOffset(100, 25),
				OnActivated = toggleMCP,
			}, {
				Corner = roact.createElement("UICorner", {
					CornerRadius = UDim.new(0, 8),
				}),
			}),
		},
	}
end

return mcpWindow
