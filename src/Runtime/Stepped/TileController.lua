local upsideEnginePlugin = script.Parent.Parent.Parent
local windows = upsideEnginePlugin.Windows
local util = upsideEnginePlugin.Util

local uis = game:GetService("UserInputService")
local coreGui = game:GetService("CoreGui")

local plugin = plugin or getfenv().PluginManager():CreatePlugin()
local mouse = plugin:GetMouse()

local upsideObject = require(upsideEnginePlugin.Classes.UpsideObject)
local tileEditor = require(windows.TileEditor)
local explorer = require(windows.Explorer)
local getOffset = require(util.getOffset)

local mouseButton = Enum.UserInputType.MouseButton1
local baseTile = upsideObject.new("PhysicalObject")

local tileScreen = coreGui:WaitForChild("TileScreen")
local instance = baseTile.Instance
local repositionate = true
instance.Parent = tileScreen

local function getSizes()
	local size = math.clamp(tileEditor.size or 0, 25, 1000)
	local tileSize = UDim2.fromOffset(size, size)

	return size, tileSize
end

local function getPosition(xp, yp, size)
	local x, y = math.round(xp / size), math.round(yp / size)
	local position = Vector2.new(x, y) * size

	return UDim2.fromOffset(position.X, position.Y)
end

local function findByPos(env, position)
	for _, object in pairs(env.Content) do
		local instance = object.Instance
		if instance.ClassName ~= "ImageLabel" then
			continue
		elseif instance.AbsolutePosition == position then
			return object
		end
	end

	return
end

local function clone(scene, env)
	local clon = baseTile:Clone(scene)
	local cInstance = clon.Instance
	cInstance.ImageTransparency = 0
	cInstance.Position -= getOffset(scene.Instance.GameFrame.Position)
	cInstance.ZIndex = tileEditor.zIndex or 1
	cInstance.Parent = scene.Instance

	env:AddOne(clon, clon.Id)
	clon:SetScene(scene)
	clon.CanCollide = tileEditor.canCollide
end

local function getEnv(scene)
	local env = scene.Objects:FindByName("TileEnv")
	if env and env.ClassName == "Environment" then
		return env
	end

	env = upsideObject.new("Environment")
	env:SetScene(scene)
	env:SetName("TileEnv")

	return env
end

return function(scene)
	if not tileEditor.placeModeEnabled then
		repositionate = true
		return
	elseif repositionate then
		local sInstance = scene.Instance.GameFrame
		local sPosition = sInstance.Position

		local size = getSizes()
		local position = getPosition(sPosition.X.Offset, sPosition.Y.Offset, size)

		repositionate = false
		sInstance.Position = UDim2.fromScale(0.5, 0.5) + position
	end

	local size, tileSize = getSizes()
	local env = getEnv(scene)

	local cropData = tileEditor:getCropData()
	local position = getPosition(mouse.X, mouse.Y, size)
	tileScreen.Grid.TileSize = tileSize

	instance.Image = tileEditor.imageId or ""
	instance.ImageTransparency = 0.75
	instance.ImageRectOffset = cropData.position
	instance.ImageRectSize = cropData.size

	instance.Position = position
	instance.Size = tileSize

	if not uis:IsMouseButtonPressed(mouseButton) then
		return
	end

	local cTile = findByPos(env, instance.AbsolutePosition)
	local isCtrl = uis:IsKeyDown(Enum.KeyCode.LeftControl)

	if isCtrl and cTile then
		env:RemoveOne(cTile.Id)
		cTile:Destroy()
	elseif not isCtrl and not cTile then
		clone(scene, env)
	end

	explorer:update()
end
