local selection = game:GetService("Selection")
local getObjectByInstance = require(script.Parent.Parent.Parent.Util.getObjectByInstance)
local explorer = require(script.Parent.Parent.Parent.Windows.Explorer)

return {
	key = "D",
	action = function(scene)
		local selected = selection:Get()[1]
		local object = getObjectByInstance(selected)

		if not selected or not object then
			return
		end

		local clon = object:Clone()
		clon:SetScene(scene)
		explorer:update()
	end,
}
