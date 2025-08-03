local UpsideObject = require(script.Parent.Parent.Classes.UpsideObject)
return function(scene)
	local env = scene.Objects:FindByName("TileEnv")
	if env and env.ClassName == "Environment" then
		return env
	end

	env = UpsideObject.new("Environment")
	env:SetScene(scene)
	env:SetName("TileEnv")

	return env
end
