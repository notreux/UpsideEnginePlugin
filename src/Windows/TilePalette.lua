local coreGui = game:GetService("CoreGui")
local upsideEnginePlugin = script.Parent.Parent

local tilesData = require(upsideEnginePlugin.Util.tilesData)
local space = require(upsideEnginePlugin.AppData.Space)
local studioComponents = require(upsideEnginePlugin.DevPackages.StudioComponents)
local roact = require(upsideEnginePlugin.DevPackages.Roact)
local window = require(upsideEnginePlugin.Classes.Window)
local contentManager = require(upsideEnginePlugin.DevPackages.UpsideEngine.Private.Util.Graphics.ContentManager)

local sizesCache = {}
local savedTiles = tilesData.getTiles()

local tilesDataChanged = Instance.new("BindableEvent")
local tilePalette = window.new("Tile Palette") :: tilePalette
tilePalette.tilemapId = ""
tilePalette.tileName = ""
tilePalette.canCollide = false
tilePalette.tilemapResolution = Vector2.zero
tilePalette.windowSize = Vector2.new(700, 700)
tilePalette.placeModeEnabled = false
tilePalette.gridEnabled = false
tilePalette.selectedPosition = Vector2.zero
tilePalette.fitMode = false
tilePalette.tilesDataChanged = tilesDataChanged.Event
tilePalette.tilesData = {}

local function getAspectScaledUDim2(imageSize: Vector2): UDim2
	if imageSize.X == 0 or imageSize.Y == 0 then
		return UDim2.fromScale(0, 0)
	end

	local aspectRatio = imageSize.X / imageSize.Y
	local widthScale, heightScale

	if aspectRatio >= 1 then
		widthScale = 1
		heightScale = 1 / aspectRatio
	else
		widthScale = aspectRatio
		heightScale = 1
	end

	return UDim2.fromScale(widthScale, heightScale)
end

local function saveTileData()
	local name = ("%d,%d"):format(tilePalette.selectedPosition.X, tilePalette.selectedPosition.Y)
	local data = {
		name = tilePalette.tileName,
		canCollide = tilePalette.canCollide,
		zIndex = tilePalette.zIndex,
	}

	if data.name == "" and not data.canCollide and not data.zIndex then
		tilePalette.tilesData[name] = nil
		return
	end

	tilePalette.tilesData[name] = data
	tilesDataChanged:Fire()
end

local function onCanCollideChange()
	tilePalette.canCollide = not tilePalette.canCollide
	saveTileData()
	tilePalette:update()
end

local function onZIndexChanged(text)
	local number = tonumber(text)
	if typeof(number) ~= "number" and text ~= "" then
		return
	end

	tilePalette.zIndex = if text ~= "" then number else nil
	saveTileData()
	tilePalette:update()
end

local function onTileNameChanged(text)
	tilePalette.tileName = text
	saveTileData()
	tilePalette:update()
end

local function switchPlaceMode()
	tilePalette.placeModeEnabled = not tilePalette.placeModeEnabled
	tilePalette:update()
end

local function switchGridMode()
	tilePalette.gridEnabled = not tilePalette.gridEnabled
	tilePalette:update()
end

local function switchFitMode()
	tilePalette.fitMode = not tilePalette.fitMode
	tilePalette:update()
end

local function selectTile(rbx)
	local name = rbx.Name
	local position = name:split(",")

	local x = tonumber(position[1])
	local y = tonumber(position[2])

	local newTile = tilePalette.tilesData[name] or {}
	tilePalette.selectedPosition = Vector2.new(x, y)
	tilePalette.tileName = newTile.name
	tilePalette.canCollide = newTile.canCollide
	tilePalette.zIndex = newTile.zIndex

	tilePalette:update()
end

function tilePalette:open(tilemapId)
	local size = sizesCache[tilemapId]
	local savedData = savedTiles[tilemapId]

	if not size then
		local image = contentManager.createSafeEditableImage(tilemapId)
		sizesCache[tilemapId] = image.Size
		size = image.Size
		image:Destroy()
	end

	if savedData then
		self.tilesData = savedData.tilesData
	else
		self.tilesData = {}
	end

	tilePalette.tilemapId = tilemapId
	tilePalette.tilemapResolution = size
	tilePalette.store:set("enabled", true)
	selectTile({ Name = "0,0" })
end

function tilePalette:create()
	local placeMode = self.placeModeEnabled and "Enabled" or "Disabled"
	local grid = self.gridEnabled and "Enabled" or "Disabled"
	local fit = self.fitMode and "Enabled" or "Disabled"

	local selectedScene = space.CurrentScene.Id
	coreGui.TileScreen.Enabled = self.gridEnabled

	local tileSize = math.clamp(tilePalette.tileSize or 0, 4, 128)
	local selectionBoxes = {}
	local selectionBoxesCount = (tilePalette.tilemapResolution or Vector2.one) / tileSize

	local cols = selectionBoxesCount.X
	local rows = selectionBoxesCount.Y

	for x = 0, cols - 1 do
		for y = 0, rows - 1 do
			local posX, posY = x * tileSize, y * tileSize
			local name = ("%d,%d"):format(posX, posY)
			local selected = posX == tilePalette.selectedPosition.X --
				and posY == tilePalette.selectedPosition.Y

			selectionBoxes[name] = roact.createElement(studioComponents.Button, {
				Text = "",
				BackgroundTransparency = if selected then 1 else 0.7,
				BackgroundColorStyle = Enum.StudioStyleGuideColor.MainText,
				BorderColorStyle = Enum.StudioStyleGuideColor.MainText,
				Position = if tilePalette.fitMode
					then UDim2.fromScale(x / cols, y / rows)
					else UDim2.fromOffset(posX, posY),
				Size = if tilePalette.fitMode
					then UDim2.fromScale(1 / cols, 1 / rows)
					else UDim2.fromOffset(tileSize, tileSize),
				OnActivated = selectTile,
			})
		end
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

			roact.createElement(studioComponents.Button, {
				Text = "Fit Mode: " .. fit,
				BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(110, 25),
				Disabled = not selectedScene,
				OnActivated = switchFitMode,
			}),
		},
		content = {
			TileSettings = roact.createElement("Frame", {
				BackgroundTransparency = 0.95,
				Position = UDim2.new(0, 0, 0, 50),
				Size = UDim2.new(1, 0, 0, 45),
			}, {
				LabelBg = roact.createElement("Frame", {
					BorderSizePixel = 0,
					BackgroundTransparency = 0.9,
					Size = UDim2.new(1, 0, 0, 20),
				}, {
					Label = roact.createElement(studioComponents.Label, {
						Text = "Selected Tile Settings",
						TextXAlignment = Enum.TextXAlignment.Left,
						Position = UDim2.fromOffset(5, 0),
					}),
				}),
				Content = roact.createElement("Frame", {
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.zero,
					Position = UDim2.fromOffset(5, 12),
					Size = UDim2.new(1, 0, 0, 40),
				}, {
					ABName = roact.createElement(studioComponents.TextInput, {
						PlaceholderText = "Name",
						Text = self.tileName or "",
						Size = UDim2.new(0, 80, 0, 15),
						letterLimit = 34,
						Disabled = not selectedScene,
						OnChanged = onTileNameChanged,
					}),
					AZIndex = roact.createElement(studioComponents.TextInput, {
						PlaceholderText = "ZIndex",
						Text = self.zIndex or "",
						Size = UDim2.new(0, 46, 0, 15),
						letterLimit = 34,
						Disabled = not selectedScene,
						OnChanged = onZIndexChanged,
					}),
					ZZCanCollideContainer = roact.createElement("Frame", {
						BackgroundTransparency = 1,
						Size = UDim2.new(0, 80, 0, 15),
					}, {
						CanCollide = roact.createElement(studioComponents.Checkbox, {
							Label = "Can Collide",
							Value = self.canCollide or false,
							Size = UDim2.new(0, 80, 0, 15),
							Disabled = not selectedScene,
							OnActivated = onCanCollideChange,
						}),
					}),
					UIListLayout = roact.createElement("UIListLayout", {
						HorizontalAlignment = Enum.HorizontalAlignment.Left,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						FillDirection = Enum.FillDirection.Horizontal,
						Padding = UDim.new(0, 5),
					}),
				}),
			}),

			Canvas = roact.createElement(studioComponents.ScrollFrame, {
				ScrollingDirection = Enum.ScrollingDirection.XY,
				Position = UDim2.new(0, 0, 0, 100),
				Size = if tilePalette.fitMode then UDim2.new(1, 0, 1, -100) else UDim2.new(1, 0, 1, -100),
				BorderSizePixel = 0,
			}, {
				studioComponents.withTheme(function(theme)
					return roact.createFragment({
						roact.createElement("ImageLabel", {
							BackgroundColor3 = theme:GetColor(Enum.StudioStyleGuideColor.CategoryItem),
							BorderColor3 = theme:GetColor(Enum.StudioStyleGuideColor.InputFieldBorder),
							BorderSizePixel = 0,
							AnchorPoint = Vector2.new(0, 0),
							Position = UDim2.new(0, 0, 0, 0),
							Size = if self.fitMode
								then getAspectScaledUDim2(self.tilemapResolution)
								else UDim2.new( --
									0,
									self.tilemapResolution.X,
									0,
									self.tilemapResolution.Y
								),
							Image = self.tilemapId,
							ResampleMode = Enum.ResamplerMode.Pixelated,
						}, selectionBoxes),
					})
				end),
			}),
		},
	}
end

type tilePalette = typeof(tilePalette)

return tilePalette
