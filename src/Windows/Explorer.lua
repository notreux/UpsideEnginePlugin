local uePlugin = script.Parent.Parent
local packages = uePlugin.DevPackages
local components = uePlugin.Components
local appData = uePlugin.AppData
local classes = uePlugin.Classes

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)

local sceneElement = require(components.SceneElement)
local window = require(classes.Window)
local message = require(components.Message)

local space = require(appData.Space)
local icons = require(appData.Icons)

local menus = require(uePlugin.Menus)
local upsideObject = require(uePlugin.Classes.UpsideObject)
local getOffset = require(uePlugin.Util.getOffset)

local explorer = window.new("Explorer")
local selection = game:GetService("Selection")
local nothing = {}

local sections = {
	"Camera",
	"LightingEnvironment",
	"SoundEnvironment",
	"ParticleEnvironment",
}

local function onNewObject()
	local result = menus.CreateObject:ShowAsync()
	if not result then
		return
	end

	local scene = space.CurrentScene
	if not scene.Instance then
		-- The scene was closed while the menu was open
		return
	end

	local object = upsideObject.new(result.Text)

	local instance = object.Instance
	if instance.ClassName == "ImageLabel" then
		instance.Position -= getOffset(scene.Instance.GameFrame.Position)
		instance.Image = icons[result.Text]
	end

	if object.ClassName == "Particle" then
		instance.Visible = false
	end

	object:SetScene(scene)
	explorer:update()
end

function explorer.toggleCollpsableSection()
	explorer.collapsed = not explorer.collapsed
	explorer:update()
end

function explorer.onSearch(text)
	explorer.search = text
	explorer:update()
end

function explorer:create()
	local blacklist = {}
	local objects = {}
	local services = {}

	local selectedScene = space.CurrentScene.Id
	local sceneObjects = space.CurrentScene.Objects or nothing
	menus.ElementOptions:Clear()
	menus.load(menus.ElementOptions)

	if menus.MoveTo then
		menus.MoveTo:Clear()
		menus.MoveTo:AddNewAction(tostring(math.random()), "Scene", icons.Scene)
	end

	local search = string.lower(self.search or "")
	for _, env in sceneObjects do
		if typeof(env) ~= "table" or env.ClassName ~= "Environment" then
			continue
		end

		if menus.MoveTo then
			menus.MoveTo:AddNewAction(tostring(math.random()), env.Name, icons[env.ClassName])
		end

		for _, object in pairs(env.Content) do
			if typeof(object) ~= "table" or not object.Id then
				continue
			end

			blacklist[object.Id] = true
		end
	end

	for _, object in sceneObjects do
		-- What is left of a destroyed object has no id and no name
		if typeof(object) ~= "table" or not object.Id or blacklist[object.Id] then
			continue
		end

		-- The text is searched as it is written: with a pattern, typing "(" or "%" was an error
		local name = string.lower(tostring(object.Name))
		if search ~= "" and not string.find(name, search, 1, true) then
			continue
		end

		objects[object.Id] = roact.createElement(sceneElement, {
			object = object,
			update = explorer.update,
			distance = 30,
		})
	end

	for _, section in sections do
		local object = space.CurrentScene[section]
		if not (object and object.Id) then
			continue
		end

		services[object.Id] = roact.createElement(sceneElement, {
			name = object.ClassName,
			update = explorer.update,
			object = object,
			distance = 0,
		})
	end

	return {
		toolbar = {
			roact.createElement(studioComponents.Button, {
				Text = "Create Object",
				BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(110, 25),
				Disabled = not selectedScene,
				OnActivated = onNewObject,
			}),
		},
		content = {
			if typeof(space.Message) == "string" then roact.createElement(message, { Text = space.Message }) else nil,
			roact.createElement("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
			roact.createElement(studioComponents.TextInput, {
				PlaceholderText = "Search...",
				Disabled = not selectedScene,
				Size = UDim2.new(0.95, 0, 0, 25),
				OnChanged = self.onSearch,
			}),
			roact.createElement("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 4),
			}),
			roact.createElement(studioComponents.ScrollFrame, {
				Size = UDim2.fromScale(0.95, 0.75),
				BorderSizePixel = 0,
			}, {
				roact.createElement(studioComponents.VerticalCollapsibleSection, {
					HeaderText = "Objects",
					Size = UDim2.fromScale(0.95, 0),
					BorderSizePixel = 0,
					Collapsed = if selectedScene then self.collapsed else true,
					OnToggled = self.toggleCollpsableSection,
				}, roact.createFragment(objects)),
				roact.createFragment(services),
			}),
		},
	}
end

explorer.search = ""
selection.SelectionChanged:Connect(explorer.update)

return explorer
