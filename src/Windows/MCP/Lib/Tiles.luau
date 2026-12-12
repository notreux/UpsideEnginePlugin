-- The tilemaps of the palette and the tiles of a scene, in the grid the tile editor places them on
local upsideEnginePlugin = script.Parent.Parent.Parent.Parent
local getTileSizes = require(upsideEnginePlugin.Util.getTileSizes)
local tilesData = require(upsideEnginePlugin.Util.tilesData)
local editor = require(script.Parent.Editor)

local TILE_ENV = "TileEnv"
local SHOWN_NAMES = 40

local tiles = {}

local function sortedKeys(dictionary): { string }
	local keys = {}
	for key in dictionary do
		table.insert(keys, key)
	end

	table.sort(keys)
	return keys
end

-- The side of a cell of the grid of a tilemap, in pixels of the scene, and the side of a tile in its
-- image. They are the numbers the tile editor uses
function tiles.getSizes(tilemap): (number, number)
	local inImage = math.clamp(tonumber(tilemap.tileSize) or 0, 16, 1000)
	local scale = tonumber(tilemap.tilemapScale)
	local inScene = getTileSizes(inImage, scale)

	return inScene, inImage
end

-- Tilemaps in the order of their names, so that the same question always has the same answer
function tiles.getTilemaps()
	local found = {}
	for _, tilemap in tilesData.getTiles() do
		if typeof(tilemap) == "table" and typeof(tilemap.imageId) == "string" then
			table.insert(found, tilemap)
		end
	end

	table.sort(found, function(a, b)
		return tostring(a.name) < tostring(b.name)
	end)

	return found
end

function tiles.findTilemap(name: any)
	editor.text(name, "tilemap_name")

	local tilemaps = tiles.getTilemaps()
	for _, tilemap in tilemaps do
		if tilemap.name == name then
			return tilemap
		end
	end

	local names = {}
	for _, tilemap in tilemaps do
		table.insert(names, tostring(tilemap.name))
	end

	if #names == 0 then
		return editor.fail("There are no tilemaps yet. The user adds them in the Tilemap Editor of the plugin")
	end

	return editor.fail(('There is no tilemap named "%s". The tilemaps are: %s'):format(name, table.concat(names, ", ")))
end

-- Tiles are told by the name the user gave them in the palette. A tile without a name is told by where
-- it is in the image, written as "@x,y"
function tiles.getTileName(tilemap, key: string): string
	local data = tilemap.tilesData and tilemap.tilesData[key]
	local name = typeof(data) == "table" and data.name
	return if typeof(name) == "string" and name ~= "" then name else "@" .. key
end

-- Where a tile is in the image of its tilemap ("x,y") and what the palette says of it
function tiles.findTile(tilemap, name: any): (string, any)
	editor.text(name, "tile_name")

	local stored = if typeof(tilemap.tilesData) == "table" then tilemap.tilesData else {}
	local x, y = name:match("^@(%d+),(%d+)$")
	if x then
		local key = ("%d,%d"):format(tonumber(x), tonumber(y))
		return key, stored[key] or {}
	end

	local names = {}
	for _, key in sortedKeys(stored) do
		local data = stored[key]
		if typeof(data) ~= "table" or typeof(data.name) ~= "string" or data.name == "" then
			continue
		elseif data.name == name then
			return key, data
		end

		table.insert(names, data.name)
	end

	local shown = table.concat(names, ", ", 1, math.min(#names, SHOWN_NAMES))
	if #names > SHOWN_NAMES then
		shown ..= (" and %d more"):format(#names - SHOWN_NAMES)
	elseif #names == 0 then
		shown = "none, the user has to name them in the Tile Palette"
	end

	return editor.fail(('The tilemap "%s" has no tile named "%s". Its tiles are: %s'):format(
		tostring(tilemap.name),
		name,
		shown
	))
end

-- The position of the center of a cell, as the tile editor works it out
function tiles.toPosition(column: number, row: number, size: number): UDim2
	local position = Vector2.new(column, row) * size
	return UDim2.fromOffset(position.X, position.Y)
end

-- The column or row of a position. Positions are whole pixels, so with a tile size that is not a whole
-- number a tile can be one pixel away from its cell
function tiles.toCell(offset: number, size: number): number
	-- Adding zero turns the "-0" that rounding can give into a plain 0
	local nearest = math.round(offset / size)
	if math.abs(offset - nearest * size) <= 1 then
		return nearest + 0
	end

	return math.round(offset / size * 1000) / 1000 + 0
end

function tiles.getEnv(scene)
	local env = scene.Objects:FindByName(TILE_ENV)
	return if env and env.ClassName == "Environment" then env else nil
end

function tiles.isTileEnv(object): boolean
	return typeof(object) == "table" and object.ClassName == "Environment" and object.Name == TILE_ENV
end

export type Tile = {
	object: any,
	image: string,
	key: string,
	x: number,
	y: number,
}

-- Every tile of the scene: which part of which image it shows and where it is
function tiles.list(scene): { Tile }
	local env = tiles.getEnv(scene)
	local found = {}
	if not env then
		return found
	end

	for _, object in next, env.Content do
		local instance = typeof(object) == "table" and rawget(object, "Instance")
		if typeof(instance) ~= "Instance" or not instance:IsA("ImageLabel") then
			-- What is left of a destroyed tile
			continue
		end

		local offset = instance.ImageRectOffset
		local position = instance.Position
		table.insert(found, {
			object = object,
			image = instance.Image,
			key = ("%d,%d"):format(offset.X, offset.Y),
			x = position.X.Offset,
			y = position.Y.Offset,
		})
	end

	return found
end

-- As the tile editor removes a tile
function tiles.remove(scene, tile: Tile)
	local env = tiles.getEnv(scene)
	local object = tile.object
	local id = rawget(object, "Id")

	if env and id and env:HasOne(id) then
		env:RemoveOne(id)
	end

	pcall(object.Destroy, object)
end

export type Area = { column: number, row: number, toColumn: number, toRow: number }

-- A cell, or a rectangle of them when it comes with where it ends. Both ends are part of it
function tiles.readArea(value: any, what: string): Area
	if typeof(value) ~= "table" then
		editor.fail(what .. " is not a cell")
	end

	local column = editor.number(value.column, what .. ".column")
	local row = editor.number(value.row, what .. ".row")
	local toColumn = if value.to_column ~= nil then editor.number(value.to_column, what .. ".to_column") else column
	local toRow = if value.to_row ~= nil then editor.number(value.to_row, what .. ".to_row") else row

	return {
		column = math.min(column, toColumn),
		row = math.min(row, toRow),
		toColumn = math.max(column, toColumn),
		toRow = math.max(row, toRow),
	}
end

function tiles.countCells(area: Area): number
	return (math.floor(area.toColumn - area.column) + 1) * (math.floor(area.toRow - area.row) + 1)
end

function tiles.isInside(area: Area, column: number, row: number): boolean
	return column >= area.column and column <= area.toColumn and row >= area.row and row <= area.toRow
end

-- Cells as few rectangles as a simple pass gives: runs along each row, joined with the same run of the
-- row below. Each one is [column, row] or [column, row, to_column, to_row]
function tiles.toAreas(cells: { { number } }): { { number } }
	local whole, loose = {}, {}
	for _, cell in cells do
		local column, row = cell[1], cell[2]
		if column % 1 == 0 and row % 1 == 0 then
			whole[row] = whole[row] or {}
			whole[row][column] = true
		else
			table.insert(loose, { column, row })
		end
	end

	local rows = {}
	for row in whole do
		table.insert(rows, row)
	end
	table.sort(rows)

	local areas, open = {}, {}
	for _, row in rows do
		local columns = {}
		for column in whole[row] do
			table.insert(columns, column)
		end
		table.sort(columns)

		local continued = {}
		local index = 1
		while index <= #columns do
			local from = columns[index]
			local to = from
			while columns[index + 1] == to + 1 do
				index += 1
				to = columns[index]
			end
			index += 1

			local run = from .. ":" .. to
			local above = open[run]
			if above and above[4] == row - 1 then
				above[4] = row
				continued[run] = above
			else
				local area = { from, row, to, row }
				table.insert(areas, area)
				continued[run] = area
			end
		end

		open = continued
	end

	for index, area in areas do
		if area[1] == area[3] and area[2] == area[4] then
			areas[index] = { area[1], area[2] }
		end
	end

	table.sort(loose, function(a, b)
		return if a[2] ~= b[2] then a[2] < b[2] else a[1] < b[1]
	end)

	return table.move(loose, 1, #loose, #areas + 1, areas)
end

return tiles
