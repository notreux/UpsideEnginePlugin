local ReplicatedStorage = game:GetService("ReplicatedStorage")
local uePlugin = script.Parent.Parent

local packages = uePlugin.DevPackages
local appData = uePlugin.AppData
local windows = uePlugin.Windows

local replicateScenes = require(uePlugin.Util.replicateScenes)
local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)

local icons = require(appData.Icons)
local space = require(appData.Space)

local explorer = require(windows.Explorer)
local tilemapEditor = require(windows.TilemapEditor)
local SpriteEditor = require(windows.SpriteEditor)
local upsideObject = require(uePlugin.Classes.UpsideObject)
local upsideEngine = require(packages.upsideengine)
local pluginSupportService = upsideEngine.GetService("PluginSupportService")

local scene = roact.PureComponent:extend("Scene")
local sceneStorage = game.ServerStorage:FindFirstChild("Scenes")

if not sceneStorage then
	sceneStorage = Instance.new("Folder")
	sceneStorage.Name = "Scenes"
	sceneStorage.Parent = game.ServerStorage
end

function scene:init()
	local store = self.props.store
	self.store = store

	local data = self.props.data
	local upsideScene

	local screen = Instance.new("ScreenGui")
	screen.IgnoreGuiInset = true
	screen.Parent = sceneStorage

	if data then
		upsideScene = data
	else
		upsideScene = upsideObject.new("Scene")
		upsideScene:SetName("unnamed-" .. upsideScene.Id:sub(1, 4))
		upsideScene.Instance.Lighting.Visible = false
		space.Scenes[upsideScene.Id] = upsideScene
	end

	upsideScene.Instance.Parent = screen
	upsideScene.SoundEnvironment.Instance.Name = upsideScene.Name
	screen.Name = upsideScene.Name

	store:set("scene", upsideScene)
	self:setState({
		action = "Open",
	})

	function self.select()
		self.props.Selected = true
	end

	local renameNonce = 0

	function self.rename(text)
		renameNonce = renameNonce + 1
		local myNonce = renameNonce
		local oldName = upsideScene.Name

		upsideScene:SetName(text)
		screen.Name = text

		task.delay(0.8, function()
			if myNonce ~= renameNonce or text == "" or oldName == text then
				return
			end
			print("Renaming scene to:", text)
			replicateScenes()
		end)
	end

	function self.delete()
		self.props.onDelete()
		local sceneEditor = ReplicatedStorage:GetAttribute("SceneEditor")
		if space.CurrentScene.Id == upsideScene.Id then
			space.CurrentScene = {}
			ReplicatedStorage:SetAttribute("SceneEditor", "none")
		elseif sceneEditor == "none" then
			replicateScenes()
		end

		space.Scenes[upsideScene.Id] = nil
		explorer:update()
		upsideScene:Destroy()
		screen:Destroy()
	end

	function self.toggle()
		local isOpening = self.state.action == "Open"
		local parent = isOpening and game.StarterGui or sceneStorage
		local currentSceneId = space.CurrentScene.Id
		local sceneEditor = ReplicatedStorage:GetAttribute("SceneEditor")

		if
			currentSceneId ~= nil and currentSceneId ~= upsideScene.Id
			or sceneEditor ~= "none" and sceneEditor ~= space.EditorId
		then
			return
		end

		space.CurrentScene = isOpening and upsideScene or {}
		self:setState({ action = isOpening and "Close" or "Open" })

		if isOpening then
			ReplicatedStorage:SetAttribute("SceneEditor", space.EditorId)
		else
			pluginSupportService:SavePluginContent(space.Scenes)
			ReplicatedStorage:SetAttribute("SceneEditor", "none")
		end

		explorer:update()
		SpriteEditor:update()
		tilemapEditor:update()
		screen.Parent = parent
	end
end

function scene:render()
	local object = self.store:get("scene")

	return roact.createElement(studioComponents.Button, {
		Text = "",
		BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
		Size = UDim2.fromOffset(200, 200),
		OnActivated = self.select,
	}, {
		roact.createElement("UIAspectRatioConstraint", {}),
		roact.createElement("ImageLabel", {
			Image = icons.Scene,
			ResampleMode = Enum.ResamplerMode.Pixelated,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.3),
			Size = UDim2.fromScale(0.4, 0.4),
		}),

		roact.createElement(studioComponents.TextInput, {
			PlaceholderText = "Name...",
			Text = object.Name,
			letterLimit = 12,
			Position = UDim2.fromScale(0.1, 0.55),
			Size = UDim2.fromScale(0.8, 0.15),
			OnChanged = self.rename,
		}),

		roact.createElement(studioComponents.Button, {
			Text = self.state.action,
			Position = UDim2.fromScale(0.1, 0.7),
			Size = UDim2.fromScale(0.4, 0.2),
			OnActivated = self.toggle,
		}),

		roact.createElement(studioComponents.Button, {
			Text = "Delete",
			Position = UDim2.fromScale(0.5, 0.7),
			Size = UDim2.fromScale(0.4, 0.2),
			OnActivated = self.delete,
		}),
	})
end

return scene
