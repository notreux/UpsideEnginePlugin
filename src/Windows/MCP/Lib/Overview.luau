-- What a scene has, told briefly: the first thing to read before changing it
local objects = require(script.Parent.Objects)
local tiles = require(script.Parent.Tiles)

local MAX_OBJECTS = 300

local function widen(range, value)
	range[1] = math.min(range[1], value)
	range[2] = math.max(range[2], value)
end

return function(scene)
	local byImage = {}
	for _, tilemap in tiles.getTilemaps() do
		byImage[tilemap.imageId] = byImage[tilemap.imageId] or tilemap
	end

	local summaries, order = {}, {}
	local otherTiles = 0

	for _, tile in tiles.list(scene) do
		local tilemap = byImage[tile.image]
		if not tilemap then
			otherTiles += 1
			continue
		end

		local size = tiles.getSizes(tilemap)
		local column, row = tiles.toCell(tile.x, size), tiles.toCell(tile.y, size)
		local summary = summaries[tilemap]

		if not summary then
			summary = {
				tilemap_name = tilemap.name,
				tile_size = size,
				tiles = 0,
				columns = { column, column },
				rows = { row, row },
				by_tile = {},
			}

			summaries[tilemap] = summary
			table.insert(order, summary)
		end

		local name = tiles.getTileName(tilemap, tile.key)
		summary.tiles += 1
		summary.by_tile[name] = (summary.by_tile[name] or 0) + 1
		widen(summary.columns, column)
		widen(summary.rows, row)
	end

	table.sort(order, function(a, b)
		return tostring(a.tilemap_name) < tostring(b.tilemap_name)
	end)

	local entries = objects.list(scene)
	local shown = {}
	for index = 1, math.min(#entries, MAX_OBJECTS) do
		shown[index] = objects.brief(entries[index])
	end

	return {
		scene_name = scene.Name,
		scene_id = scene.Id,
		objects = shown,
		objects_not_shown = if #entries > MAX_OBJECTS then #entries - MAX_OBJECTS else nil,
		tilemaps = order,
		tiles_of_no_tilemap = if otherTiles > 0 then otherTiles else nil,
	}
end
