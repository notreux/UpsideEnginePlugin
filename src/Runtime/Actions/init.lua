local RunService = game:GetService("RunService")
local uis = game:GetService("UserInputService")
local space = require(script.Parent.Parent.AppData.Space)

local keyCode = Enum.KeyCode
local cooldown = 0.3

local keybinds = {}
local cooldowns = {}

for _, keybind in ipairs(script.Parent.Actions:GetChildren()) do
	local data = require(keybind)
	keybinds[data.key] = data.action
end

RunService.Heartbeat:Connect(function()
	local scene = space.CurrentScene
	local now = os.clock()

	if not scene.Instance then
		return
	end

	for key, action in keybinds do
		local shiftPressed = uis:IsKeyDown(Enum.KeyCode.LeftShift)
		local keyPressed = uis:IsKeyDown(keyCode[key])
		local elapsedCooldownTime = now - (cooldowns[key] or 0)

		if shiftPressed and keyPressed and elapsedCooldownTime > cooldown then
			cooldowns[key] = now
			task.spawn(action, scene)
		end
	end
end)

return function() end
