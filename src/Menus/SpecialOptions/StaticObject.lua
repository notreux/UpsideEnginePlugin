local selection = game:GetService("Selection")
local getObjectByInstance = require(script.Parent.Parent.Parent.Util.getObjectByInstance)
local specialSection = require(script.Parent.Parent.Parent.Classes.SpecialSection)
local particle = specialSection.new("StaticObject")
particle.options = {
	"Set Shader",
}

function particle.actions.SetShader(object)
	selection.SelectionChanged:Once(function()
		local selected = getObjectByInstance(selection:Get()[1])
		local skip = not selected or not selected:IsA("Shader") or selected == object

		if skip then
			object:SetShader()
			return
		end

		object:SetShader(selected)
	end)

	return "Please select the shader"
end

return particle
