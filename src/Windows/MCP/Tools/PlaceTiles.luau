local Main = script.Parent.Parent
local upsideEnginePlugin = Main.Parent.Parent
local placeTile = require(upsideEnginePlugin.Util.placeTile)
local editor = require(Main.Lib.Editor)
local tiles = require(Main.Lib.Tiles)
local Types = require(Main.Types)

local MAX_CELLS = 4000

local function cellKey(position: UDim2, size: number): string
	return tiles.toCell(position.X.Offset, size) .. "," .. tiles.toCell(position.Y.Offset, size)
end

local function placeTiles(args)
	local scene = editor.getScene(true)

	-- Everything is looked up before anything is placed: a name that does not exist refuses the whole
	-- request, instead of leaving half of it done
	local plan, amount = {}, 0
	for _, entry in editor.list(args.tilemaps, "tilemaps") do
		if typeof(entry) ~= "table" then
			editor.fail("tilemaps has something that is not a tilemap")
		end

		local tilemap = tiles.findTilemap(entry.tilemap_name)
		local size, inImage = tiles.getSizes(tilemap)

		for index, tile in editor.list(entry.tiles, ('The tiles of "%s"'):format(tostring(tilemap.name))) do
			local what = ('tile %d of "%s"'):format(index, tostring(tilemap.name))
			if typeof(tile) ~= "table" then
				editor.fail(what .. " is not a tile")
			end

			local key, data = tiles.findTile(tilemap, tile.tile_name)
			local area = tiles.readArea(tile, what)
			amount += tiles.countCells(area)

			table.insert(plan, { tilemap = tilemap, size = size, inImage = inImage, key = key, data = data, area = area })
		end
	end

	if amount > MAX_CELLS then
		editor.fail(("That is %d tiles in one request and the most is %d. Split it in several requests"):format(amount, MAX_CELLS))
	end

	-- What every cell has now, for each size of cell that is going to be used
	local existing = tiles.list(scene)
	local grids = {}
	local function getGrid(size: number)
		local grid = grids[size]
		if not grid then
			grid = {}
			grids[size] = grid

			for _, tile in existing do
				local key = tiles.toCell(tile.x, size) .. "," .. tiles.toCell(tile.y, size)
				grid[key] = grid[key] or {}
				table.insert(grid[key], tile)
			end
		end

		return grid
	end

	local placed, alreadyThere, replaced = 0, 0, 0
	local function place(item, position: UDim2)
		local tilemap, size = item.tilemap, item.size
		local grid = getGrid(size)
		local key = cellKey(position, size)
		local inCell = grid[key] or {}

		for _, tile in inCell do
			if not tile.gone and tile.image == tilemap.imageId and tile.key == item.key then
				-- The tile editor does not put the same tile twice in a cell either
				alreadyThere += 1
				return
			end
		end

		if args.replace == true then
			for _, tile in inCell do
				if not tile.gone then
					tiles.remove(scene, tile)
					tile.gone = true
					replaced += 1
				end
			end
		end

		local x, y = item.key:match("^(%d+),(%d+)$")
		local object = placeTile({
			cropData = {
				position = Vector2.new(tonumber(x), tonumber(y)),
				size = Vector2.new(item.inImage, item.inImage),
			},
			tileSize = UDim2.fromOffset(size, size),
			imageId = tilemap.imageId,
			zIndex = tonumber(item.data.zIndex),
			canCollide = item.data.canCollide == true,
			correctPosition = false,
			position = position,
		})

		local tile = {
			object = object,
			image = tilemap.imageId,
			key = item.key,
			x = position.X.Offset,
			y = position.Y.Offset,
		}

		-- The new tile counts for the cells that come after it, in every size of cell
		table.insert(existing, tile)
		for otherSize, otherGrid in grids do
			local otherKey = tiles.toCell(tile.x, otherSize) .. "," .. tiles.toCell(tile.y, otherSize)
			otherGrid[otherKey] = otherGrid[otherKey] or {}
			table.insert(otherGrid[otherKey], tile)
		end

		placed += 1
	end

	for _, item in plan do
		local area = item.area
		for row = area.row, area.toRow do
			for column = area.column, area.toColumn do
				place(item, tiles.toPosition(column, row, item.size))
			end
		end
	end

	editor.refresh()

	return {
		placed = placed,
		already_there = if alreadyThere > 0 then alreadyThere else nil,
		replaced = if replaced > 0 then replaced else nil,
	}
end

return {
	name = "PlaceTiles",
	changes = true,
	run = placeTiles,
} :: Types.Tool
