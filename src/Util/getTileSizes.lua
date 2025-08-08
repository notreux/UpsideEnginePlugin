return function(pxTileSize, tilemapScale)
	local size = pxTileSize * 6
	size *= if not tilemapScale then 1 else math.max(tilemapScale or 0, 0.1)

	return size, UDim2.fromOffset(size, size)
end
