local upsideEnginePlugin = script.Parent.Parent
local tilemapEditor = require(upsideEnginePlugin.Windows.TilemapEditor)
return function()
	local size = tilemapEditor:getPxTileSize()
	size *= 6
	size *= if not tilemapEditor.tilemapScale then 1 else math.max(tilemapEditor.tilemapScale or 0, 0.1)

	return size, UDim2.fromOffset(size, size)
end
