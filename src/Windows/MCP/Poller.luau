-- Asks the MCP server for requests and sends back what the plugin answers. Plugins cannot be called
-- from outside Studio, so it is the plugin that keeps asking: the server holds each question until it
-- has a request or some seconds go by
local HttpService = game:GetService("HttpService")

-- Not the port of the Roblox Studio MCP server, which the first version of this shared with it: the
-- plugin of one took the requests meant for the other when both were in use
local URI = "http://localhost:44790"
local RECEIVE_ENDPOINT = "/request"
local SEND_ENDPOINT = "/response"

-- Tells the server which requests this plugin knows. A plugin from before this number existed sends
-- none, and the server does not give it the tools that came later
local PROTOCOL = 2

-- Between two questions when the server answers, and after each one in a row that it does not
local PAUSE = 0.1
local RETRY_TIMES = { 1, 2, 3, 5 }

local HAS_REQUEST = 200
local NO_REQUEST = 423

local DISABLED = "The connection is disabled in the Upside Engine plugin. The user enables it in the MCP window of the plugin"

local poller = {}
poller.__index = poller

export type Reply = { id: string, response: string, error: boolean? }

-- Replaced in the tests, where there is no server to ask
function poller.request(method: string, endpoint: string, body: any?)
	return pcall(function()
		return HttpService:RequestAsync({
			Url = URI .. endpoint,
			Method = method,
			Headers = {
				["Content-Type"] = "application/json",
			},
			Body = if body then HttpService:JSONEncode(body) else nil,
			Compress = Enum.HttpCompression.None,
		})
	end)
end

-- handle gets what the server sent and gives what to answer, or nothing when there is nobody to answer.
-- onChanged is called when the server starts or stops being there
function poller.new(handle: (message: string) -> Reply?, onChanged: () -> ())
	return setmetatable({
		handle = handle,
		onChanged = onChanged,
		isConnected = false,
		isHandling = false,
		run = nil,
	}, poller)
end

function poller:isRunning(): boolean
	return self.run ~= nil
end

function poller:setConnected(isConnected: boolean)
	if self.isConnected ~= isConnected then
		self.isConnected = isConnected
		task.spawn(self.onChanged)
	end
end

-- One request at a time: a tool that waits, as opening a scene does, is not mixed with the next one
function poller:answer(message: string)
	while self.isHandling do
		task.wait()
	end

	self.isHandling = true
	local sucess, reply = pcall(self.handle, message)
	self.isHandling = false

	if sucess and reply then
		poller.request("POST", SEND_ENDPOINT, reply)
	end
end

function poller:refuse(message: string)
	local sucess, body = pcall(HttpService.JSONDecode, HttpService, message)
	if sucess and typeof(body) == "table" and typeof(body.id) == "string" then
		poller.request("POST", SEND_ENDPOINT, { id = body.id, response = DISABLED, error = true })
	end
end

function poller:start()
	if self.run then
		return
	end

	-- Tells this start from the next one: a question to the server cannot be taken back, so a loop
	-- that was stopped only notices when its question comes back
	local run = {}
	self.run = run

	task.spawn(function()
		local failures = 0
		while self.run == run do
			local sucess, response = poller.request("GET", RECEIVE_ENDPOINT .. "?plugin=" .. PROTOCOL)
			local status = if sucess and typeof(response) == "table" then response.StatusCode else nil
			local isThere = status == HAS_REQUEST or status == NO_REQUEST
			local message = if status == HAS_REQUEST and typeof(response.Body) == "string" and response.Body ~= ""
				then response.Body
				else nil

			if self.run ~= run then
				-- Stopped while the server was asked. A request that came with the answer is not left
				-- without one: whoever made it would wait until the server gave up
				if message and self.run then
					self:answer(message)
				elseif message then
					self:refuse(message)
				end

				break
			end

			self:setConnected(isThere)

			if message then
				self:answer(message)
			end

			if isThere then
				failures = 0
				task.wait(PAUSE)
			else
				failures += 1
				task.wait(RETRY_TIMES[math.min(failures, #RETRY_TIMES)])
			end
		end
	end)
end

function poller:stop()
	self.run = nil
	self:setConnected(false)
end

return poller
