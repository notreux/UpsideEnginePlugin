local runService = game:GetService("RunService")
local uis = game:GetService("UserInputService")

local space = require(script.Parent.Parent.AppData.Space)
local modules = {}
local movementKeys = {
	Enum.KeyCode.W,
	Enum.KeyCode.A,
	Enum.KeyCode.S,
	Enum.KeyCode.D,
}

local WARN_TIME = 10
local lastWarning = {}

for _, module in pairs(script:GetChildren()) do
	table.insert(modules, { name = module.Name, run = require(module) })
end

-- Every module runs on its own: an error in one of them must not stop the others, and none of them can
-- hold the frame. An error that repeats every frame is told once in a while
local function run(module, scene, deltaTime)
	local sucess, message = pcall(module.run, scene, deltaTime)
	if sucess then
		return
	end

	local now = os.clock()
	if now - (lastWarning[module.name] or -WARN_TIME) >= WARN_TIME then
		lastWarning[module.name] = now
		warn(("[Upside Engine] %s: %s"):format(module.name, tostring(message)))
	end
end

local connection = runService.RenderStepped:Connect(function(deltaTime)
	local scene = space.CurrentScene
	local leftShift = uis:IsKeyDown(Enum.KeyCode.LeftShift)

	for _, key in movementKeys do
		local isKeyPressed = uis:IsKeyDown(key)
		if leftShift and isKeyPressed then
			return
		end
	end

	if not scene.Instance then
		return
	end

	for _, module in ipairs(modules) do
		task.spawn(run, module, scene, deltaTime)
	end
end)

return function()
	return connection
end
