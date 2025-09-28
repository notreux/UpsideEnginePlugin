local AssetService = game:GetService("AssetService")
local coreGui = game:GetService("CoreGui")
local uePlugin = script.Parent.Parent
local windows = uePlugin.Windows
local packages = uePlugin.DevPackages
local appData = uePlugin.AppData
local classes = uePlugin.Classes
local components = uePlugin.Components
local util = uePlugin.Util

local copyTable = require(uePlugin.DevPackages.upsideengine.Lib.Util.Internal.CopyTable)
local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)

local window = require(classes.Window)
local TilemapElement = require(components.TilemapElement)

local space = require(appData.Space)
local pluginData = require(util.tilesData)
local tilePalette = require(windows.TilePalette)

local savedTiles = pluginData.getTiles()
local tilemapEditor = window.new("Tilemap Editor") :: tilemapEditor
tilemapEditor.windowSize = Vector2.new(925, 300)
tilemapEditor.tilemapName = ""
tilemapEditor.imageId = ""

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

local function isEditableImageEnabled()
	AssetService:CreateEditableImage({ Size = Vector2.one })
end

local function onTilemapRename(text)
	tilemapEditor.tilemapName = text
	tilemapEditor:update()
end

local function onTilemapChanged(text)
	tilemapEditor.imageId = text
	tilemapEditor:update()
end

local function onSizeChanged(text)
	local number = tonumber(text)
	if typeof(number) ~= "number" then
		return
	end

	tilePalette.tileSize = number
	tilemapEditor.tileSize = number
	tilemapEditor:update()
	tilePalette:update()
end

local function onTilemapScaleChanged(text)
	local number = tonumber(text)
	if typeof(number) ~= "number" then
		return
	end

	tilemapEditor.tilemapScale = number
	tilemapEditor:update()
end

local function openTilePalette()
	tilePalette:open(tilemapEditor.imageId)
end

local function saveTilemap()
	local data = {
		name = tilemapEditor.tilemapName,
		imageId = tilemapEditor.imageId,
		tileSize = tilemapEditor.tileSize,
		tilemapScale = tilemapEditor.tilemapScale,
		tilesData = copyTable(tilePalette.tilesData),
	}

	savedTiles[data.imageId] = data
	tilemapEditor:update()
end

function tilemapEditor:getPxTileSize()
	return math.clamp(tilemapEditor.tileSize or 0, 16, 1000)
end

function tilemapEditor:create()
	local savedTilesElements = {}
	local selectedScene = space.CurrentScene.Id
	local editableImagedEnabled = pcall(isEditableImageEnabled) -- if sucess editable images are enabled
	pluginData.saveTiles(savedTiles)

	for _, data in savedTiles do
		savedTilesElements[data.name] = roact.createElement(TilemapElement, {
			data = data,
			savedTiles = savedTiles,
			tileEditor = tilemapEditor,
			Disabled = not selectedScene,
		})
	end

	return {
		toolbar = {},
		content = {
			if editableImagedEnabled
				then roact.createElement("Frame", {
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
										Text = self.tilemapName,
										Size = UDim2.new(1, 0, 0, 15),
										letterLimit = 34,
										Disabled = not selectedScene,
										OnChanged = onTilemapRename,
									}),
									roact.createElement(studioComponents.TextInput, {
										PlaceholderText = "Tilemap URL (rbxassetid://)",
										Text = self.imageId,
										Size = UDim2.new(1, 0, 0, 15),
										letterLimit = 34,
										Disabled = not selectedScene,
										OnChanged = onTilemapChanged,
									}),
									roact.createElement(studioComponents.TextInput, {
										PlaceholderText = "Tile Size (16, 32, 64, etc.)",
										Text = self.tileSize,
										Size = UDim2.new(1, 0, 0, 15),
										letterLimit = 34,
										Disabled = not selectedScene,
										OnChanged = onSizeChanged,
									}),
									roact.createElement(studioComponents.TextInput, {
										PlaceholderText = "Tilemap Scale (1, 2, 3, etc.)",
										Text = self.tilemapScale,
										Size = UDim2.new(1, 0, 0, 15),
										letterLimit = 34,
										Disabled = not selectedScene,
										OnChanged = onTilemapScaleChanged,
									}),
									roact.createElement(studioComponents.Button, {
										Text = "Open in Tile Palette",
										BorderColorStyle = Enum.StudioStyleGuideColor.Border,
										Size = UDim2.new(1, 0, 0, 20),
										Disabled = not selectedScene,
										OnActivated = openTilePalette,
									}),
									roact.createElement(studioComponents.Button, {
										Text = "Save tilemap",
										BorderColorStyle = Enum.StudioStyleGuideColor.Border,
										Size = UDim2.new(1, 0, 0, 20),
										Disabled = not selectedScene,
										OnActivated = saveTilemap,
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
				})
				else roact.createElement(studioComponents.Label, {
					Text = "Editable Images are not enabled in this place. Please enable it in order to use the Tilemap Editor",
				}),
		},
	}
end

type tilemapEditor = typeof(tilemapEditor)
tilemapEditor:update()
tilePalette.tilesDataChanged:Connect(function()
	if savedTiles[tilemapEditor.imageId] then
		saveTilemap()
	end
end)

return tilemapEditor
