local upsideEnginePlugin = script.Parent.Parent
local upsideEngine = require(upsideEnginePlugin.DevPackages.upsideengine)
local handleRemoval = require(upsideEnginePlugin.Util.handleRemoval)

local upsideObject = {}
function upsideObject.new(name)
	local obj = upsideEngine.new(name)
	local instance = obj.Instance

	local cn
	cn = instance.Destroying:Connect(function()
		cn:Disconnect()
		handleRemoval(obj, instance)
	end)

	return obj
end

return upsideObject
