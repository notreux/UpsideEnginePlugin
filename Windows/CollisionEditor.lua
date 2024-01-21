local uePlugin = script.Parent.Parent
local packages = uePlugin.DevPackages
local classes = uePlugin.Classes

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)
local window = require(classes.Window)
local getObjectByInstance = require(uePlugin.Util.getObjectByInstance)

local collisionEditor = window.new("Collision Editor")
local selection = game:GetService("Selection")

local function inputChange(_, input)
	if
		not (
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.MouseButton2
		)
	then
		return
	end

	local mouseAction = input.UserInputType.Name .. "Down"
	local active = input.UserInputState == Enum.UserInputState.Begin

	collisionEditor[mouseAction] = active
end

local function createPoint(position, disabled)
	return roact.createElement("TextButton", {
		Text = "",
		Size = UDim2.new(0, 25, 0, 25),
		BackgroundColor3 = Color3.fromRGB(255, 80, 80),
		BackgroundTransparency = disabled and 0.7 or 0.3,
		Active = not disabled,
		AutoButtonColor = not disabled,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(position.X, position.Y),
	}, {
		roact.createElement("UICorner", {
			CornerRadius = UDim.new(1, 0),
		}),
	})
end

function collisionEditor:create()
	local object = getObjectByInstance(selection:Get()[1]) or {}
	local points = {}
	local beams = {}
	local canvasSize = 200

	if object.Id and object:IsA("PhysicalObject") and #object.Hitbox > 0 then
		for _, position in object.Hitbox or {} do
			table.insert(points, createPoint(position * canvasSize))
		end

		for i = 1, #object.Hitbox do
			local startPoint = object.Hitbox[i] * canvasSize
			local endPoint = object.Hitbox[i == #object.Hitbox and 1 or i + 1] * canvasSize

			local direction = (endPoint - startPoint).Unit
			local distance = (endPoint - startPoint).Magnitude

			local midpoint = (startPoint + endPoint) / 2
			table.insert(
				beams,
				roact.createElement("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Rotation = math.deg(math.atan2(direction.Y, direction.X)),
					Position = UDim2.fromOffset(midpoint.X, midpoint.Y),
					Size = UDim2.fromOffset(distance, 5),
					BackgroundTransparency = 0.3,
					BackgroundColor3 = Color3.fromRGB(255, 100, 100),
					BorderSizePixel = 0,
				}, {
					roact.createElement("UICorner", {
						CornerRadius = UDim.new(1, 0),
					}),
				})
			)
		end
	end

	if not self.isMoving then
		table.insert(points, createPoint(collisionEditor.position * canvasSize, true))
	end

	return {
		content = {
			if object.Id and object:IsA("PhysicalObject")
				then roact.createFragment({
					roact.createElement("Frame", {
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						BorderColor3 = Color3.fromRGB(0, 0, 0),
						BackgroundColor3 = Color3.fromRGB(255, 255, 255),
						Position = UDim2.fromOffset(0, 0),
						Size = UDim2.fromOffset(500, 500),
						ZIndex = 2,
						[roact.Event.InputBegan] = inputChange,
						[roact.Event.InputEnded] = inputChange,
					}),
					roact.createElement("ImageLabel", {
						Image = object.Instance.Image,
						BackgroundTransparency = 0,
						ResampleMode = Enum.ResamplerMode.Pixelated,
						BorderSizePixel = 2,
						BorderColor3 = Color3.fromRGB(0, 0, 0),
						BackgroundColor3 = Color3.fromRGB(255, 255, 255),
						Position = UDim2.fromOffset(25, 50),
						Size = UDim2.fromOffset(200, 200),
					}, {
						roact.createElement("ImageLabel", {
							Image = "rbxassetid://6913477412",
							BackgroundTransparency = 1,
							Size = UDim2.fromScale(1, 1),
							ImageColor3 = Color3.fromRGB(0, 0, 0),
							ScaleType = Enum.ScaleType.Tile,
							TileSize = UDim2.fromOffset(100, 100),
						}, {
							roact.createElement(studioComponents.Label, {
								Text = ("X-coordinate: %spx"):format(
									tostring(math.round(collisionEditor.position.X * 225))
								),
								Position = UDim2.fromOffset(250, 0),
								Size = UDim2.fromOffset(100, 25),
								TextXAlignment = Enum.TextXAlignment.Left,
								TextYAlignment = Enum.TextYAlignment.Center,
							}),
							roact.createElement(studioComponents.Label, {
								Text = ("Y-coordinate: %spx"):format(
									tostring(math.round(collisionEditor.position.Y * 250))
								),
								Position = UDim2.fromOffset(250, 25),
								Size = UDim2.fromOffset(100, 25),
								TextXAlignment = Enum.TextXAlignment.Left,
								TextYAlignment = Enum.TextYAlignment.Center,
							}),

							roact.createElement(studioComponents.Label, {
								Text = "Left click to add/move a collision point",
								Position = UDim2.fromOffset(250, 50),
								Size = UDim2.fromOffset(100, 25),
								TextXAlignment = Enum.TextXAlignment.Left,
								TextYAlignment = Enum.TextYAlignment.Center,
							}),
							roact.createElement(studioComponents.Label, {
								Text = "Right click to remove a collision point",
								Position = UDim2.fromOffset(250, 75),
								Size = UDim2.fromOffset(100, 25),
								TextXAlignment = Enum.TextXAlignment.Left,
								TextYAlignment = Enum.TextYAlignment.Center,
							}),
							roact.createFragment(points),
							roact.createFragment(beams),
						}),
					}),
				})
				else roact.createElement(studioComponents.Label, {
					Text = "Please select an object with physics",
				}),
		},
	}
end

selection.SelectionChanged:Connect(collisionEditor.update)
collisionEditor.position = Vector2.zero
return collisionEditor
