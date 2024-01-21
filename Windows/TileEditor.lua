local packages = script.Parent.Parent.DevPackages
local appData = script.Parent.Parent.AppData
local classes = script.Parent.Parent.Classes

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)

local window = require(classes.Window)
local space = require(appData.Space)

local coreGui = game:GetService("CoreGui")
local tileEditor = window.new("Tile Editor")
tileEditor.canCollide = false

local tileScreen = Instance.new("ScreenGui")
tileScreen.Parent = coreGui
tileScreen.Name = "TileScreen"
tileScreen.ZIndexBehavior = Enum.ZIndexBehavior.Global

local grid = Instance.new("ImageLabel")
grid.Name = "Grid"
grid.Image = "rbxassetid://6913477412"
grid.BackgroundTransparency = 1
grid.ImageColor3 = Color3.fromRGB(0, 0, 0)
grid.Size = UDim2.fromScale(1, 1)
grid.ScaleType = Enum.ScaleType.Tile
grid.TileSize = UDim2.fromOffset(100, 100)
grid.ZIndex = math.huge
grid.Parent = tileScreen

local function onCheckboxChange()
	tileEditor.canCollide = not tileEditor.canCollide
	tileEditor:update()
end

local function onImageChanged(text)
	tileEditor.imageId = text
	tileEditor:update()
end

local function onSizeChanged(text)
	local number = tonumber(text)
	if typeof(number) ~= "number" then
		return
	end

	tileEditor.size = text
	tileEditor:update()
end

local function onZIndexChanged(text)
	local number = tonumber(text)
	if typeof(number) ~= "number" then
		return
	end

	tileEditor.zIndex = text
	tileEditor:update()
end

local function switchPlaceMode()
	tileEditor.placeModeEnabled = not tileEditor.placeModeEnabled
	tileEditor:update()
end

local function switchGridMode()
	tileEditor.gridEnabled = not tileEditor.gridEnabled
	tileEditor:update()
end

function tileEditor:create()
	local selectedScene = space.CurrentScene.Id
	local placeMode = self.placeModeEnabled and "Enabled" or "Disabled"

	local grid = self.gridEnabled and "Enabled" or "Disabled"
	coreGui.TileScreen.Enabled = self.gridEnabled

	return {
		toolbar = {
			roact.createElement(studioComponents.Button, {
				Text = "Place Tile: " .. placeMode,
				BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(110, 25),
				Disabled = not selectedScene,
				OnActivated = switchPlaceMode,
			}),
			roact.createElement(studioComponents.Button, {
				Text = "Grid: " .. grid,
				BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(110, 25),
				Disabled = not selectedScene,
				OnActivated = switchGridMode,
			}),
		},
		content = {
			roact.createElement("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.new(0.95, 0, 0, 40),
			}, {
				studioComponents.withTheme(function(theme)
					return roact.createElement("Frame", {
						BackgroundColor3 = theme:GetColor(Enum.StudioStyleGuideColor.CategoryItem),
						BorderColor3 = theme:GetColor(Enum.StudioStyleGuideColor.InputFieldBorder),
						Position = UDim2.fromOffset(0, 50),
						Size = UDim2.fromOffset(245, 200),
					}, {
						roact.createElement("Frame", {
							BackgroundTransparency = 1,
							Size = UDim2.fromScale(0.8, 0.9),
							AnchorPoint = Vector2.new(0.5),
							Position = UDim2.fromScale(0.5, 0),
						}, {
							roact.createElement("UIListLayout", {
								HorizontalAlignment = Enum.HorizontalAlignment.Center,
								VerticalAlignment = Enum.VerticalAlignment.Center,
								Padding = UDim.new(0, 5),
							}),
							roact.createElement("ImageLabel", {
								BackgroundTransparency = 0.9,
								Size = UDim2.fromOffset(50, 50),
								Image = self.imageId,
								ResampleMode = Enum.ResamplerMode.Pixelated
							}),
							roact.createElement("Frame", {
								BackgroundTransparency = 1,
								Size = UDim2.fromOffset(0, 10),
							}),
							roact.createElement(studioComponents.Checkbox, {
								Label = "CanCollide",
								Value = self.canCollide,
								Disabled = not selectedScene,
								OnActivated = onCheckboxChange,
							}),
							roact.createElement(studioComponents.TextInput, {
								PlaceholderText = "Image Id",
								Text = self.imageId,
								Size = UDim2.new(1, 0, 0, 15),
								letterLimit = 34,
								Disabled = not selectedScene,
								OnChanged = onImageChanged,
							}),
							roact.createElement(studioComponents.TextInput, {
								PlaceholderText = "Size (number)",
								Text = self.size,
								Size = UDim2.new(1, 0, 0, 15),
								letterLimit = 34,
								Disabled = not selectedScene,
								OnChanged = onSizeChanged,
							}),
							roact.createElement(studioComponents.TextInput, {
								PlaceholderText = "ZIndex",
								Text = self.zIndex,
								Size = UDim2.new(1, 0, 0, 15),
								letterLimit = 34,
								Disabled = not selectedScene,
								OnChanged = onZIndexChanged,
							}),
						}),
					})
				end),
			}),
		},
	}
end

return tileEditor
