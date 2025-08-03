local Main = script.Parent.Parent
local upsideEnginePlugin = Main.Parent.Parent
local Space = require(upsideEnginePlugin.AppData.Space)
local placeTile = require(upsideEnginePlugin.Util.placeTile)
local tilesData = require(upsideEnginePlugin.Util.tilesData)
local Types = require(Main.Types)

local function placeTiles(args: Types.ToolArgs): string?
	print(args)
	if not args["PlaceTiles"] then
		return nil
	elseif not Space.CurrentScene then
		return "The user needs to open the scene to perform this operation"
	end

	local tiles = args["PlaceTiles"].tiles

	for _, tile in tiles do
		local data = tilesData.getTiles()
		local tileData = data[tile.name]
		if not tileData then
			continue
		end

		local tileSize = tonumber(tileData.size)
		local cropData = tileData.cropData

		placeTile({
			cropData = cropData,
			tileSize = UDim2.fromOffset(tileSize, tileSize),
			imageId = tileData.imageId,
			zIndex = tileData.zIndex,
			canCollide = tileData.canCollide,
			correctPosition = false,
			position = UDim2.fromOffset(tile.x, tile.y),
		})
	end

	return "Tiles placed successfully"
end

return placeTiles :: Types.ToolFunction
