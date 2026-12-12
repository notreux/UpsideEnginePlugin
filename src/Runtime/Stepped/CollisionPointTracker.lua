local selection = game:GetService("Selection")
local upsideEnginePlugin = script.Parent.Parent.Parent
local mouseTracker = require(upsideEnginePlugin.Runtime.MouseTracker)
local getObjectByInstance = require(upsideEnginePlugin.Util.getObjectByInstance)
local collisionEditor = require(upsideEnginePlugin.Windows.CollisionEditor)

local function findNeartestPoint(object, position)
	local index = 0
	local neartest = math.huge

	for i, point in object.Hitbox do
		local distance = (point - position).Magnitude
		if distance < neartest then
			neartest = distance
			index = i
		end
	end

	return index, neartest * 250
end

return function(scene)
	local selected = selection:Get()[1]
	local object = getObjectByInstance(selected)
	local widget = collisionEditor.store:get("widget")

	-- The selected instance can belong to a scene that is not open here: then there is no object for it
	if not widget or not selected or not object or typeof(object.Hitbox) ~= "table" then
		return
	end

	local position = widget:GetRelativeMousePosition()
	local x = math.clamp(position.X, 0, 225) / 225
	local y = math.clamp(position.Y, 0, 250) / 250
	position = Vector3.new(math.clamp(x - math.sin(1 - x) * 0.15, 0, 1), math.clamp(y - math.sin(1 - y) * 0.3, 0, 1))

	collisionEditor.position = position
	collisionEditor:update()

	if
		collisionEditor.sameClick
		and (mouseTracker.mouseButton1Down and collisionEditor.IsMoving or mouseTracker.mouseButton2Down)
	then
		return
	elseif mouseTracker.mouseButton1Down then
		local index, distance = findNeartestPoint(object, position)
		index = if index == 0 then #object.Hitbox + 1 else index
		collisionEditor.sameClick = true

		if distance > 25 and not collisionEditor.isMoving then
			table.insert(object.Hitbox, index, position)
			return
		end

		object.Hitbox[index] = position
		collisionEditor.isMoving = true
		return
	elseif mouseTracker.mouseButton2Down then
		local index = findNeartestPoint(object, position)
		collisionEditor.sameClick = true

		table.remove(object.Hitbox, index)
		return
	end

	collisionEditor.sameClick = false
	collisionEditor.isMoving = false
end
