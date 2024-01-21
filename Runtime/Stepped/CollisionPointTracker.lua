local selection = game:GetService("Selection")
local getObjectByInstance = require(script.Parent.Parent.Parent.Util.getObjectByInstance)
local collisionEditor = require(script.Parent.Parent.Parent.Windows.CollisionEditor)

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

	return index, neartest * 200
end

return function(scene)
	local selected = selection:Get()[1]
	local object = getObjectByInstance(selected) or {}
	local widget = collisionEditor.store:get("widget")

	if not widget or not selected or not (selected:GetAttribute("ClassNameHistory") or ""):match("PhysicalObject") then
		return
	end

	local position = widget:GetRelativeMousePosition()
	local x = math.clamp(position.X, 0, 225) / 225
	local y = math.clamp(position.Y, 0, 250) / 250
	position = Vector2.new(math.clamp(x - math.sin(1 - x) * 0.15, 0, 1), math.clamp(y - math.sin(1 - y) * 0.3, 0, 1))

	collisionEditor.position = position
	collisionEditor:update()

	if
		collisionEditor.sameClick
		and (collisionEditor.MouseButton1Down and collisionEditor.IsMoving or collisionEditor.MouseButton2Down)
	then
		return
	elseif collisionEditor.MouseButton1Down then
		local index, distance = findNeartestPoint(object, position)
		collisionEditor.sameClick = true

		if distance > 25 and not collisionEditor.isMoving then
			table.insert(object.Hitbox, position)
			return
		end

		object.Hitbox[index] = position
		collisionEditor.isMoving = true
		return
	elseif collisionEditor.MouseButton2Down then
		local index = findNeartestPoint(object, position)
		collisionEditor.sameClick = true

		table.remove(object.Hitbox, index)
		return
	end

	collisionEditor.sameClick = false
	collisionEditor.isMoving = false
end
