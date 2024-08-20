local coreGui = game:GetService("CoreGui")

local uePlugin = script.Parent.Parent
local windows = uePlugin.Windows
local packages = uePlugin.DevPackages
local appData = uePlugin.AppData
local classes = uePlugin.Classes
local components = uePlugin.Components
local util = uePlugin.Util

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)

local window = require(classes.Window)
local TileElement = require(components.TileElement)

local space = require(appData.Space)
local pluginData = require(util.tilesData)
local imageCropper = require(windows.ImageCropper)

local savedTiles = pluginData.getTiles()

local tileEditor = window.new("Tile Editor")
tileEditor.windowSize = Vector2.new(925, 300)
tileEditor.canCollide = false
tileEditor.cropEnabled = false
tileEditor.tileName = ""
tileEditor.cropData = {
	position = Vector2.zero,
	size = Vector2.zero,
}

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

local function onTileRename(text)
	tileEditor.tileName = text
	tileEditor:update()
end

local function onCheckboxChange()
	tileEditor.canCollide = not tileEditor.canCollide
	tileEditor:update()
end

local function onCropCheckboxChange()
	tileEditor.cropEnabled = not tileEditor.cropEnabled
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

local function cropTile()
	local store = imageCropper.store

	if not store:get("enabled") then
		imageCropper:open(tileEditor.imageId)
		return
	end

	store:set("enabled", false)
	imageCropper:update()
end

local function addToTileList()
	local data = {
		name = tileEditor.tileName,
		imageId = tileEditor.imageId,
		canCollide = tileEditor.canCollide,
		cropEnabled = tileEditor.cropEnabled,
		zIndex = tileEditor.zIndex,
		size = tileEditor.size,
		cropData = table.clone(tileEditor.cropData),
	}

	savedTiles[data.name] = data
	tileEditor:update()
end

function tileEditor:getCropData()
	local cropData = self.cropData
	local canCrop = cropData.Size ~= Vector2.zero

	return if canCrop and tileEditor.cropEnabled
		then cropData
		else {
			position = Vector2.zero,
			size = Vector2.zero,
		}
end

function tileEditor:create()
	local selectedScene = space.CurrentScene.Id
	local placeMode = self.placeModeEnabled and "Enabled" or "Disabled"

	local cropData = self:getCropData()
	local grid = self.gridEnabled and "Enabled" or "Disabled"
	coreGui.TileScreen.Enabled = self.gridEnabled
	pluginData.saveTiles(savedTiles)

	local savedTilesElements = {}
	for _, data in savedTiles do
		savedTilesElements[data.name] = roact.createElement(TileElement, {
			data = data,
			savedTiles = savedTiles,
			tileEditor = tileEditor,
			Disabled = not selectedScene,
		})
	end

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
					return roact.createFragment({
						roact.createElement("Frame", {
							BackgroundColor3 = theme:GetColor(Enum.StudioStyleGuideColor.CategoryItem),
							BorderColor3 = theme:GetColor(Enum.StudioStyleGuideColor.InputFieldBorder),
							Position = UDim2.new(0, 0, 0, 50),
							Size = UDim2.fromOffset(200, 200),
						}, {
							roact.createElement("ImageLabel", {
								BackgroundTransparency = 0.9,
								Size = UDim2.fromOffset(180, 180),
								Position = UDim2.fromOffset(10, 10),
								Image = self.imageId,
								ResampleMode = Enum.ResamplerMode.Pixelated,
								ImageRectOffset = cropData.position,
								ImageRectSize = cropData.size,
							}),
						}),
						roact.createElement("Frame", {
							BackgroundColor3 = theme:GetColor(Enum.StudioStyleGuideColor.CategoryItem),
							BorderColor3 = theme:GetColor(Enum.StudioStyleGuideColor.InputFieldBorder),
							Position = UDim2.fromOffset(210, 50),
							Size = UDim2.fromOffset(300, 200),
						}, {
							roact.createElement("Frame", {
								BackgroundTransparency = 1,
								Size = UDim2.fromScale(0.8, 0.9),
								AnchorPoint = Vector2.new(0.5, 0.5),
								Position = UDim2.fromScale(0.5, 0.5),
							}, {
								roact.createElement("UIListLayout", {
									HorizontalAlignment = Enum.HorizontalAlignment.Center,
									VerticalAlignment = Enum.VerticalAlignment.Center,
									Padding = UDim.new(0, 5),
								}),

								roact.createElement(studioComponents.TextInput, {
									PlaceholderText = "Name",
									Text = self.tileName,
									Size = UDim2.new(1, 0, 0, 15),
									letterLimit = 34,
									Disabled = not selectedScene,
									OnChanged = onTileRename,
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

								roact.createElement(studioComponents.Checkbox, {
									Label = "CanCollide",
									Value = self.canCollide,
									Disabled = not selectedScene,
									OnActivated = onCheckboxChange,
								}),
								roact.createElement(studioComponents.Checkbox, {
									Label = "Crop enabled",
									Value = self.cropEnabled,
									Disabled = not selectedScene,
									OnActivated = onCropCheckboxChange,
								}),

								roact.createElement(studioComponents.Button, {
									Text = "Crop tile",
									BorderColorStyle = Enum.StudioStyleGuideColor.Border,
									Size = UDim2.new(1, 0, 0, 20),
									Disabled = not selectedScene,
									OnActivated = cropTile,
								}),
								roact.createElement(studioComponents.Button, {
									Text = "Save Tile",
									BorderColorStyle = Enum.StudioStyleGuideColor.Border,
									Size = UDim2.new(1, 0, 0, 20),
									Disabled = not selectedScene,
									OnActivated = addToTileList,
								}),
							}),
						}),
						roact.createElement("Frame", {
							BackgroundColor3 = theme:GetColor(Enum.StudioStyleGuideColor.CategoryItem),
							BorderColor3 = theme:GetColor(Enum.StudioStyleGuideColor.InputFieldBorder),
							Position = UDim2.fromOffset(520, 50),
							Size = UDim2.fromOffset(358, 200),
						}, {
							roact.createElement(studioComponents.ScrollFrame, {
								Size = UDim2.fromScale(1, 1),
								ScrollingDirection = Enum.ScrollingDirection.Y,
								BorderSizePixel = 0,
								Layout = {
									ClassName = "UIGridLayout",
									CellPadding = UDim2.fromOffset(5, 5),
									CellSize = UDim2.fromOffset(110, 110),
								},
							}, roact.createFragment(savedTilesElements)),
						}),
					})
				end),
			}),
		},
	}
end

imageCropper.onConfirm:Connect(function()
	local cropData = imageCropper:getCropData()
	tileEditor.cropData = cropData
	tileEditor:update()
end)

tileEditor:update()
return tileEditor
