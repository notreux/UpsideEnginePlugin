local HttpService = game:GetService("HttpService")
local Main = script.Parent.Parent
local upsideEnginePlugin = Main.Parent.Parent
local getTileSizes = require(upsideEnginePlugin.Util.getTileSizes)
local tilesData = require(upsideEnginePlugin.Util.tilesData)
local Types = require(Main.Types)

local function getTilemaps(args: Types.ToolArgs): string?
	if not args["GetTilemaps"] then
		return nil
	end

	local tilemaps = {}
	for _, tilemap in tilesData.getTiles() do
		local tiles = {}
		for _, tile in tilemap.tilesData do
			if not tile.name or tile.name == "" then
				continue
			end

			table.insert(tiles, tile)
		end

		if #tiles == 0 then
			continue
		end

		table.insert(tilemaps, {
			tilemapName = tilemap.name,
			tileSize = getTileSizes(tilemap.tileSize),
			tiles = tiles,
		})
	end

	local response = HttpService:JSONEncode({
		screenSizeX = workspace.CurrentCamera.ViewportSize.X,
		screenSizeY = workspace.CurrentCamera.ViewportSize.Y,
		tilemaps = tilemaps,
	}) :: any

	return response
end

return getTilemaps :: Types.ToolFunction
