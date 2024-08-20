local selection = game:GetService("Selection")
local specialSection = require(script.Parent.Parent.Parent.Classes.SpecialSection)
local particle = specialSection.new("Shader")
particle.options = {
	"Set Source",
}

function particle.actions.SetSource(object)
	selection.SelectionChanged:Once(function()
		local selected = selection:Get()[1]
		local isValid = selected and selected:IsA("ModuleScript") or selected ~= object

		if not isValid then
			return
		end

		object:SetSource(selected)
		object.Instance:SetAttribute("Path", object.Path)
	end)

	return "Please select the Source (Module Script)"
end

return particle
