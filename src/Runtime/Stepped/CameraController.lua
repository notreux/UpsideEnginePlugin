local userInputService = game:GetService("UserInputService")
local upsideEnginePlugin = script.Parent.Parent.Parent
local windows = upsideEnginePlugin.Windows

local tilemapEditor = require(upsideEnginePlugin.Windows.TilemapEditor)
local getTileSizes = require(upsideEnginePlugin.Util.getTileSizes)
local tilePalette = require(windows.TilePalette)
local last = os.clock()

local speed = 1000
local keyCode = Enum.KeyCode
local controls = {
	W = Vector2.new(0, 1),
	A = Vector2.new(1, 0),
	S = Vector2.new(0, -1),
	D = Vector2.new(-1, 0),
	Up = Vector2.new(0, 1),
	Left = Vector2.new(1, 0),
	Down = Vector2.new(0, -1),
	Right = Vector2.new(-1, 0),
}

return function(scene, deltaTime)
	local now = os.clock()
	local tileEnabled = tilePalette.placeModeEnabled

	if tileEnabled and now - last < 0.1 then
		return
	end

	local tileSize = getTileSizes(tilemapEditor:getPxTileSize(), tilemapEditor.tilemapScale)
	local instance = scene.Instance and scene.Instance:FindFirstChild("GameFrame")
	local size = Vector2.new(tileSize, tileSize)
	last = now

	if not instance then
		return
	end

	for key, value in controls do
		local isPressed = userInputService:IsKeyDown(keyCode[key])
		if not isPressed then
			continue
		end

		value *= tileEnabled and size or deltaTime * speed
		instance.Position += UDim2.fromOffset(value.X, value.Y)
	end
end
