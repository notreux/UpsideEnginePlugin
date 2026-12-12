local Main = script.Parent.Parent
local editor = require(Main.Lib.Editor)
local tiles = require(Main.Lib.Tiles)
local Types = require(Main.Types)

local MAX_AREAS = 2000

local function getTiles(args)
	local scene = editor.getScene()
	local only = if args.tilemap_name ~= nil then tiles.findTilemap(args.tilemap_name) else nil

	local hasRegion = args.column ~= nil or args.row ~= nil or args.to_column ~= nil or args.to_row ~= nil
	local region = if hasRegion then tiles.readArea(args, "the region") else nil

	local byImage = {}
	for _, tilemap in tiles.getTilemaps() do
		byImage[tilemap.imageId] = byImage[tilemap.imageId] or tilemap
	end

	local groups, order = {}, {}
	for _, tile in tiles.list(scene) do
		local tilemap = byImage[tile.image]
		if not tilemap or (only and tilemap ~= only) then
			continue
		end

		local size = tiles.getSizes(tilemap)
		local column, row = tiles.toCell(tile.x, size), tiles.toCell(tile.y, size)
		if region and not tiles.isInside(region, column, row) then
			continue
		end

		local group = groups[tilemap]
		if not group then
			group = { tilemap = tilemap, size = size, cells = {} }
			groups[tilemap] = group
			table.insert(order, group)
		end

		local name = tiles.getTileName(tilemap, tile.key)
		group.cells[name] = group.cells[name] or {}
		table.insert(group.cells[name], { column, row })
	end

	table.sort(order, function(a, b)
		return tostring(a.tilemap.name) < tostring(b.tilemap.name)
	end)

	local tilemaps = {}
	local left = MAX_AREAS
	local isCut = false

	for _, group in order do
		local names = {}
		for name in group.cells do
			table.insert(names, name)
		end
		table.sort(names)

		local shown = {}
		for _, name in names do
			local areas = tiles.toAreas(group.cells[name])
			if #areas > left then
				areas = table.move(areas, 1, left, 1, {})
				isCut = true
			end

			left -= #areas
			if #areas > 0 then
				table.insert(shown, { tile_name = name, areas = areas })
			end
		end

		table.insert(tilemaps, {
			tilemap_name = group.tilemap.name,
			tile_size = group.size,
			tiles = shown,
		})
	end

	return {
		scene_name = scene.Name,
		tilemaps = tilemaps,
		note = if isCut
			then ("Only the first %d areas are here. Ask for a part of the scene with column, row, to_column and to_row"):format(
				MAX_AREAS
			)
			else nil,
	}
end

return {
	name = "GetTiles",
	changes = false,
	run = getTiles,
} :: Types.Tool
