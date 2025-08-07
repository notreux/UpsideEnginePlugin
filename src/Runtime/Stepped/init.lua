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

for _, module in pairs(script:GetChildren()) do
	table.insert(modules, require(module))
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

	for _, f in ipairs(modules) do
		f(scene, deltaTime)
	end
end)

return function()
	return connection
end
