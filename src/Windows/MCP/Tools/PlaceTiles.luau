local Main = script.Parent.Parent
local upsideEnginePlugin = Main.Parent.Parent
local getTileSizes = require(upsideEnginePlugin.Util.getTileSizes)
local Space = require(upsideEnginePlugin.AppData.Space)
local placeTile = require(upsideEnginePlugin.Util.placeTile)
local tilesData = require(upsideEnginePlugin.Util.tilesData)
local Types = require(Main.Types)
local tilemapsData = tilesData.getTiles()

local function findTilemapByName(name: string)
	for _, tilemap in tilemapsData do
		if tilemap.name == name then
			return tilemap
		end
	end

	return nil
end

local function findTileByName(tilemapData: tilesData.tilemapData, name: string)
	for rectOffset, tile in tilemapData.tilesData do
		if tile.name == name then
			local values = rectOffset:split(",")
			local position = Vector2.new( --
				tonumber(values[1]),
				tonumber(values[2])
			)

			return tile, position
		end
	end

	return nil
end

local function placeTiles(args: Types.ToolArgs): string?
	if not args["PlaceTiles"] then
		return nil
	elseif Space.CurrentScene.Id == nil then
		return "Error: The user needs to open a scene to perform this operation"
	end

	local tilemaps = args["PlaceTiles"].tilemaps

	for _, tilemap in tilemaps do
		local tilemapData = findTilemapByName(tilemap.tilemap_name)
		if not tilemapData then
			continue
		end

		local _, instanceTileSize = getTileSizes(tilemapData.tileSize, tilemapData.tilemapScale)
		for _, tile in tilemap.tiles do
			local tileData, rectOffset = findTileByName(tilemapData, tile.tile_name)
			if not tileData then
				return
			end

			local cropData = {
				position = rectOffset,
				size = Vector2.new(tilemapData.tileSize, tilemapData.tileSize),
			}

			placeTile({
				cropData = cropData,
				tileSize = instanceTileSize,
				imageId = tilemapData.imageId,
				zIndex = tileData.zIndex,
				canCollide = tileData.canCollide,
				correctPosition = false,
				position = UDim2.fromOffset(tile.x, tile.y),
			})
		end
	end

	return "Tiles placed successfully"
end

return placeTiles :: Types.ToolFunction
