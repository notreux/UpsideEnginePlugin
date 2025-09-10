local upsideEnginePlugin = script.Parent.Parent
local upsideEngine = require(upsideEnginePlugin.DevPackages.upsideengine)

local upsideObject = {}
function upsideObject.new(name)
	local obj = upsideEngine.new(name)
	local instance = obj.Instance

	local cn
	cn = instance.Destroying:Connect(function()
		obj.Instance = nil
		obj:Destroy()
		cn:Disconnect()
	end)

	return obj
end

return upsideObject
