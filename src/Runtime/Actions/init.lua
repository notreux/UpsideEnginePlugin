local uis = game:GetService("UserInputService")
local space = require(script.Parent.Parent.AppData.Space)

local keyCode = Enum.KeyCode
local keybinds = {}

for _, keybind in ipairs(script.Parent.Actions:GetChildren()) do
	local data = require(keybind)
	keybinds[data.key] = data.action
end

uis.InputBegan:Connect(function(input)
	local scene = space.CurrentScene
	if not scene.Instance then
		return
	end

	for key, action in pairs(keybinds) do
		local shiftPressed = uis:IsKeyDown(Enum.KeyCode.LeftShift)
		local keyPressed = input.KeyCode == keyCode[key]

		if shiftPressed and keyPressed then
			action(scene)
		end
	end
end)

return function() end
