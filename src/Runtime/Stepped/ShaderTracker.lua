local selection = game:GetService("Selection")
local upsideEnginePlugin = script.Parent.Parent.Parent
local shading = require(upsideEnginePlugin.DevPackages.upsideengine.Systems.Shading)
local getObjectByInstance = require(upsideEnginePlugin.Util.getObjectByInstance)

local function foo() end
local env = getfenv(shading.draw)
env.task = {
	synchronize = foo,
	desynchronize = foo,
}

setfenv(shading.draw, env)
setfenv(shading.onSetData, env)

local data = {}
local lastInstance = nil

selection.SelectionChanged:Connect(function()
	local instance = lastInstance or script
	local canvas = instance:FindFirstChild("Canvas")

	if not canvas or not instance:IsA("ImageLabel") then
		return
	end

	local image = instance.Image
	instance.Image = ""
	lastInstance = nil

	task.wait(0.1)
	instance:ClearAllChildren()
	instance.Image = image
end)

return function(scene)
	local selected = selection:Get()[1]
	local object = getObjectByInstance(selected)

	if not selected or not object or not object:IsA("StaticObject") then
		return
	end

	local shader = object.Shader
	if not shader or not shader.Enabled or shader.Path == "" then
		return
	end

	lastInstance = selected
	data.shadable = shading.onSetData(data, "shadable", { [object.Id] = object })
	shading.draw(data)
end
