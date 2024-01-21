local selection = game:GetService("Selection")
local getObjectByInstance = require(script.Parent.Parent.Parent.Util.getObjectByInstance)

return function(scene)
	local selected = selection:Get()[1]
	if not selected or selected:GetAttribute("ClassName") ~= "Particle" then
		return
	end

	local particle = getObjectByInstance(selected)
	if not particle.Subject or not particle.Subject.Instance or particle.Subject.Scene == "SceneId" then
		return
	end

	particle.Properties = {
		Image = particle.Instance.Image,
		ImageColor3 = particle.Instance.ImageColor3,
	}

	return particle:Emit()
end
