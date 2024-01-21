local Space = require(script.Parent.Parent.AppData.Space)
return function(instance)
	local scene = Space.CurrentScene
	for _, obj in scene.Objects or {} do
		if obj.Instance ~= instance then
			continue
		end

		return obj
	end

	return nil
end
