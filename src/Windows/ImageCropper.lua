local ServerScriptService = game:GetService("ServerScriptService")
local upsideEnginePlugin = script.Parent.Parent
local ContentManager = require(ServerScriptService.upsideEnginePlugin.DevPackages.UpsideEngine.Private.Util.Graphics.ContentManager)
local mouseTracker = require(upsideEnginePlugin.Runtime.MouseTracker)
local studioComponents = require(upsideEnginePlugin.DevPackages.StudioComponents)
local roact = require(upsideEnginePlugin.DevPackages.Roact)
local window = require(upsideEnginePlugin.Classes.Window)


local confirm = Instance.new("BindableEvent")
local imageCropper = window.new("Image Cropper")
imageCropper.windowSize = Vector2.new(700, 700)
imageCropper.imageId = ""
imageCropper.point1 = Vector2.zero
imageCropper.point2 = Vector2.zero
imageCropper.mousePosition = Vector2.zero
imageCropper.onConfirm = confirm.Event

local function confirmButton()
	confirm:Fire()
	imageCropper.store:set("enabled", false)
	imageCropper:update()
end

function imageCropper:open(imageId)
	imageCropper.store:set("enabled", true)
	imageCropper.imageId = imageId
	imageCropper:update()
end

function imageCropper:getCropData()
	local widget: DockWidgetPluginGui = imageCropper.store:get("widget")

	if not widget then
		return {
			position = Vector2.zero,
			size = Vector2.zero,
		}
	end

	--stylua: ignore start
	local correction = Vector2.new(1, 48)
	local absoluteSize = widget.AbsoluteSize - correction

	local image = ContentManager.loadImage(imageCropper.imageId)
	local scale = image.Size / absoluteSize

	local position = Vector2.new(
		math.min(imageCropper.point1.X, imageCropper.point2.X),
		math.min(imageCropper.point1.Y, imageCropper.point2.Y)
	)

	position -= correction
	position = Vector2.new(
		math.max(position.X, 0),
		math.max(position.Y, 0)
	)

	local size = Vector2.new(
		math.max(imageCropper.point1.X, imageCropper.point2.X),
		math.max(imageCropper.point1.Y, imageCropper.point2.Y)
	) - position


	size -= correction
	size = Vector2.new(
		math.abs(size.X),
		math.abs(size.Y)
	)
	--stylua: ignore end

	return {
		position = position * scale,
		size = size * scale,
	}
end

function imageCropper:create()
	local position = imageCropper.point1
	local size = if imageCropper.point2 == Vector2.zero then imageCropper.mousePosition else imageCropper.point2
	size = size - position

	return {
		toolbar = {
			roact.createElement(studioComponents.Button, {
				Text = "Confirm",
				BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(110, 25),
				OnActivated = confirmButton,
			}),
		},
		content = {
			studioComponents.withTheme(function(theme)
				return roact.createFragment({
					roact.createElement("ImageLabel", {
						BackgroundColor3 = theme:GetColor(Enum.StudioStyleGuideColor.CategoryItem),
						BorderColor3 = theme:GetColor(Enum.StudioStyleGuideColor.InputFieldBorder),
						BorderSizePixel = 1,
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.new(0, 1, 1, -2),
						Size = UDim2.new(1, -2, 1, -50),
						Image = self.imageId,
						ResampleMode = Enum.ResamplerMode.Pixelated,
						[roact.Event.InputBegan] = mouseTracker.listenChanges,
						[roact.Event.InputEnded] = mouseTracker.listenChanges,
					}, {}),
					roact.createElement("Frame", {
						BackgroundColor3 = Color3.fromRGB(255, 22, 22),
						BorderColor3 = Color3.fromRGB(255, 147, 147),
						BorderSizePixel = 2,
						BackgroundTransparency = 0.8,
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.fromOffset(position.X, position.Y),
						Size = UDim2.fromOffset(size.X, -size.Y),
					}),
				})
			end),
		},
	}
end

return imageCropper
