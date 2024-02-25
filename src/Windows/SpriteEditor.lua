local uePlugin = script.Parent.Parent
local packages = uePlugin.DevPackages
local components = uePlugin.Components
local classes = uePlugin.Classes

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)
local spriteSheetPlayer = require(components.SpriteSheetPlayer)
local window = require(classes.Window)
local getObjectByInstance = require(uePlugin.Util.getObjectByInstance)

local spriteEditor = window.new("Sprite Editor")
local selection = game:GetService("Selection")

local function AddSpriteSheet()
	local object: Sprite = getObjectByInstance(selection:Get()[1])
	if not object then
		return
	end

	object:SetSpriteSheet(("new sprite - %s"):format(tostring(math.random())), "", Vector2.one)
	spriteEditor:update()
end

function spriteEditor:create()
	local object = getObjectByInstance(selection:Get()[1]) or {}
	local spriteSheets = {}

	for name, data in object.Sprites or {} do
		if not data.Url then
			continue
		end

		local id = object.Id .. name
		spriteSheets[id] = roact.createElement(spriteSheetPlayer, {
			Name = name,
			Object = object,
			Update = self.update,
			Url = data.Url,
			XAxe = data.Frames.X + 1,
			YAxe = data.Frames.Y + 1,
		})
	end

	return {
		toolbar = {
			roact.createElement(studioComponents.Button, {
				Text = "Add Sprite Sheet",
				BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(110, 25),
				Disabled = not object.Id or not object:IsA("Sprite"),
				OnActivated = AddSpriteSheet,
			}),
		},
		content = {
			if object.Id and object:IsA("Sprite")
				then roact.createElement("Frame", {
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.fromScale(0.5, 0.15),
					Size = UDim2.fromScale(0.95, 1),
				}, {
					roact.createElement("Frame", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 20),
					}),
					roact.createElement(studioComponents.ScrollFrame, {
						Size = UDim2.fromScale(0.95, 0.85),
						BorderSizePixel = 0,
						Layout = {
							ClassName = "UIGridLayout",
							SortOrder = Enum.SortOrder.LayoutOrder,
							CellSize = UDim2.new(0, 215, 0, 140),
							CellPadding = UDim2.new(0, 5, 0, 5),
						},
					}, roact.createFragment(spriteSheets)),
				})
				else roact.createElement(studioComponents.Label, {
					Text = "Please select an sprite or character",
				}),
		},
	}
end

selection.SelectionChanged:Connect(spriteEditor.update)
return spriteEditor
