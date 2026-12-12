local Main = script.Parent.Parent
local tiles = require(Main.Lib.Tiles)
local Types = require(Main.Types)

local function getTilemaps()
	local tilemaps = {}
	for _, tilemap in tiles.getTilemaps() do
		local size = tiles.getSizes(tilemap)
		local stored = if typeof(tilemap.tilesData) == "table" then tilemap.tilesData else {}

		local keys = {}
		for key in stored do
			table.insert(keys, key)
		end
		table.sort(keys)

		local named, unnamed = {}, 0
		for _, key in keys do
			local tile = stored[key]
			if typeof(tile) ~= "table" then
				continue
			elseif typeof(tile.name) ~= "string" or tile.name == "" then
				unnamed += 1
				continue
			end

			table.insert(named, {
				tile_name = tile.name,
				collides = tile.canCollide == true,
				z_index = tonumber(tile.zIndex) or 1,
			})
		end

		table.insert(tilemaps, {
			tilemap_name = tilemap.name,
			tile_size = size,
			tiles = named,
			tiles_without_name = if unnamed > 0 then unnamed else nil,
			note = if #named == 0
				then "No tile of this tilemap has a name. The user gives them one in the Tile Palette of the plugin"
				else nil,
		})
	end

	return {
		tilemaps = tilemaps,
		note = if #tilemaps == 0
			then "There are no tilemaps. The user adds them in the Tilemap Editor of the plugin"
			else nil,
	}
end

return {
	name = "GetTilemaps",
	changes = false,
	run = getTilemaps,
} :: Types.Tool
