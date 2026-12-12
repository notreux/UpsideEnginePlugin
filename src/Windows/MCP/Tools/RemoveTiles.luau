local Main = script.Parent.Parent
local editor = require(Main.Lib.Editor)
local tiles = require(Main.Lib.Tiles)
local Types = require(Main.Types)

local function removeTiles(args)
	local scene = editor.getScene(true)

	-- The tilemap tells how big the cells are. Without the name of a tile, every tile in those cells
	-- goes, whichever tilemap it is from
	local tilemap = tiles.findTilemap(args.tilemap_name)
	local size = tiles.getSizes(tilemap)

	local wanted = {}
	for index, value in editor.list(args.areas, "areas") do
		local area = tiles.readArea(value, "area " .. index)
		local key = if value.tile_name ~= nil then tiles.findTile(tilemap, value.tile_name) else nil
		table.insert(wanted, { area = area, key = key })
	end

	local removed = 0
	for _, tile in tiles.list(scene) do
		local column, row = tiles.toCell(tile.x, size), tiles.toCell(tile.y, size)
		for _, item in wanted do
			local isAsked = tiles.isInside(item.area, column, row)
				and (item.key == nil or (tile.image == tilemap.imageId and tile.key == item.key))

			if isAsked then
				tiles.remove(scene, tile)
				removed += 1
				break
			end
		end
	end

	editor.refresh()

	return { removed = removed }
end

return {
	name = "RemoveTiles",
	changes = true,
	run = removeTiles,
} :: Types.Tool
