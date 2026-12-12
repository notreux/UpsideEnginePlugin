local upsideEnginePlugin = script.Parent.Parent.Parent
local windows = upsideEnginePlugin.Windows
local util = upsideEnginePlugin.Util

local uis = game:GetService("UserInputService")
local coreGui = game:GetService("CoreGui")

local plugin = plugin or getfenv().PluginManager():CreatePlugin()
local mouse = plugin:GetMouse()

local getTileSizes = require(upsideEnginePlugin.Util.getTileSizes)
local getSceneTileEnv = require(util.getSceneTileEnv)
local placeTile = require(util.placeTile)
local tilemapEditor = require(windows.TilemapEditor)
local upsideObject = require(upsideEnginePlugin.Classes.UpsideObject)
local tilePalette = require(windows.TilePalette)
local explorer = require(windows.Explorer)

local mouseButton = Enum.UserInputType.MouseButton1
local baseTile = upsideObject.new("PhysicalObject")

local tileScreen = coreGui:WaitForChild("TileScreen")
local instance = baseTile.Instance
local repositionate = true
instance.Parent = tileScreen

local function getPosition(xp, yp, size)
	local x, y = math.round(xp / size), math.round(yp / size)
	local position = Vector2.new(x, y) * size

	return UDim2.fromOffset(position.X, position.Y)
end

local function findByPos(env, position)
	local tiles = {}
	for _, object in env.Content do
		local instance = typeof(object) == "table" and object.Instance
		if not instance or instance.ClassName ~= "ImageLabel" then
			continue
		elseif instance.AbsolutePosition == position then
			table.insert(tiles, object)
		end
	end

	return tiles
end

return function(scene)
	if not tilePalette.placeModeEnabled then
		repositionate = true
		return
	elseif repositionate then
		local sInstance = scene.Instance.GameFrame
		local sPosition = sInstance.Position

		local size = getTileSizes(tilemapEditor:getPxTileSize(), tilemapEditor.tilemapScale)
		local position = getPosition(sPosition.X.Offset, sPosition.Y.Offset, size)

		repositionate = false
		sInstance.Position = UDim2.fromScale(0.5, 0.5) + position
	end

	local sizeInPx = tilemapEditor:getPxTileSize()
	local size, tileSize = getTileSizes(tilemapEditor:getPxTileSize(), tilemapEditor.tilemapScale)
	local env = getSceneTileEnv(scene)

	local position = getPosition(mouse.X, mouse.Y, size)
	local cropData = {
		position = tilePalette.selectedPosition,
		size = Vector2.new(sizeInPx, sizeInPx),
	}

	tileScreen.Grid.TileSize = tileSize
	instance.Image = tilePalette.tilemapId or ""
	instance.ImageTransparency = 0.75
	instance.ImageRectOffset = cropData.position
	instance.ImageRectSize = cropData.size

	instance.Position = position
	instance.Size = tileSize

	if not uis:IsMouseButtonPressed(mouseButton) then
		return
	end

	local foundTiles = findByPos(env, instance.AbsolutePosition)
	local targetTile = foundTiles[1]
	local isSameTile = false

	local isShift = uis:IsKeyDown(Enum.KeyCode.LeftShift)
	local isCtrl = uis:IsKeyDown(Enum.KeyCode.LeftControl)

	for _, tile in foundTiles do
		if tile.Instance.ImageRectOffset == tilePalette.selectedPosition then
			targetTile = tile
			isSameTile = true
		end
	end

	if isShift and isSameTile or isCtrl and targetTile then
		if env:HasOne(targetTile.Id) then
			env:RemoveOne(targetTile.Id)
		end

		targetTile:Destroy()
	elseif not isShift and not isCtrl and not (targetTile and isSameTile) then
		placeTile({
			position = instance.Position,
			cropData = cropData,
			tileSize = tileSize,
			imageId = tilePalette.tilemapId,
			zIndex = tilePalette.zIndex or 1,
			canCollide = tilePalette.canCollide,
			correctPosition = true,
		})
	else
		-- Nothing was placed or removed. Drawing the explorer again on every frame that the button is
		-- held, with every tile of the scene in it, is what made placing tiles slow
		return
	end

	explorer:update()
end
