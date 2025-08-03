local HttpService = game:GetService("HttpService")
local Main = script.Parent.Parent
local upsideEnginePlugin = Main.Parent.Parent
local tilesData = require(upsideEnginePlugin.Util.tilesData)
local Types = require(Main.Types)

local function getTiles(args: Types.ToolArgs): string?
	if not args["GetTiles"] then
		return nil
	end

	local tiles = {}

	for _, tile in tilesData.getTiles() do
		table.insert(tiles, {
			name = tile.name,
			size = tile.size,
			canCollide = tile.zIndex,
		})
	end

	local response = HttpService:JSONEncode({
		screenSizeX = workspace.CurrentCamera.ViewportSize.X,
		screenSizeY = workspace.CurrentCamera.ViewportSize.Y,
		tiles = tiles,
	}) :: any

	return response
end

return getTiles :: Types.ToolFunction
