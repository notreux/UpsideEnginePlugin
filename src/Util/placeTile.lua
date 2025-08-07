local Space = require(script.Parent.Parent.AppData.Space)
local upsideObject = require(script.Parent.Parent.Classes.UpsideObject)
local getOffset = require(script.Parent.getOffset)
local getSceneTileEnv = require(script.Parent.getSceneTileEnv)
local baseTile = upsideObject.new("PhysicalObject")

local function placeTile(params)
	local scene = Space.CurrentScene
	local cropData = params.cropData
	local tileSize = params.tileSize
	local imageId = params.imageId
	local zIndex = params.zIndex
	local canCollide = params.canCollide
	local position = params.position

	local env = getSceneTileEnv(scene)
	local clon = baseTile:Clone(scene)
	local cInstance = clon.Instance
	cInstance.Position = if params.correctPosition
		then position - getOffset(scene.Instance.GameFrame.Position)
		else position
	cInstance.ImageTransparency = 0
	cInstance.ZIndex = zIndex or 1
	cInstance.Parent = scene.Instance

	cInstance.Image = imageId or ""
	cInstance.ImageRectOffset = cropData.position
	cInstance.ImageRectSize = cropData.size
	cInstance.Size = tileSize

	env:AddOne(clon, clon.Id)
	clon:SetScene(scene)
	clon.CanCollide = canCollide
	clon.TrackCollisions = canCollide

	return clon
end

return placeTile
