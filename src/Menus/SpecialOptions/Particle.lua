local selection = game:GetService("Selection")
local getObjectByInstance = require(script.Parent.Parent.Parent.Util.getObjectByInstance)
local specialSection = require(script.Parent.Parent.Parent.Classes.SpecialSection)
local particle = specialSection.new("Particle")
particle.options = {
	"Set Subject",
}

function particle.actions.SetSubject(object)
	selection.SelectionChanged:Once(function()
		local selected = getObjectByInstance(selection:Get()[1])
		local skip = not selected or not (selected:IsA("StaticObject") or selected.Instance) or selected == object

		if skip then
			return
		end

		object:SetSubject(selected)
	end)

	return "Please select an object to set as subject"
end

return particle
