local upsideEnginePlugin = script.Parent.Parent.Parent
local wrap = require(upsideEnginePlugin.DevPackages.UpsideEngine.Private.Util.Generic.Wrap)
local mouseTracker = require(upsideEnginePlugin.Runtime.MouseTracker)
local imageCropper = require(upsideEnginePlugin.Windows.ImageCropper)

local function clampV2ToLimits(widget, v2)
	return Vector2.new(math.clamp(v2.X, 1, widget.AbsoluteSize.X - 1), math.clamp(v2.Y, 48, widget.AbsoluteSize.Y - 1))
end

local function getWidget()
	local store = imageCropper.store
	local widget = store:get("widget") :: DockWidgetPluginGui

	if not store:get("enabled") or not widget then
		return nil
	end

	return widget
end

local function onMouseChange(isDown, input: InputObject)
	local widget: DockWidgetPluginGui = getWidget()
	if not widget then
		return
	elseif isDown then
		imageCropper.point2 = Vector2.zero
	end

	local position = widget:GetRelativeMousePosition()
	local pointName = if isDown then "point1" else "point2"
	imageCropper[pointName] = clampV2ToLimits(widget, position)
end

mouseTracker.onButtonDown:Connect(wrap(onMouseChange, true))
mouseTracker.onButtonUp:Connect(wrap(onMouseChange, false))

return function(scene)
	local widget = getWidget()
	if not widget or imageCropper.point1 == Vector2.zero then
		return
	end

	imageCropper.mousePosition = clampV2ToLimits(widget, widget:GetRelativeMousePosition())
	imageCropper:update()
end
