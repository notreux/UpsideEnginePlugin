local uePlugin = script.Parent.Parent
local packages = uePlugin.DevPackages
local appData = uePlugin.AppData

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)

local icons = require(appData.Icons)
local space = require(appData.Space)
local menus = require(uePlugin.Menus)

local handleRemoval = require(uePlugin.Util.handleRemoval)

local selection = game:GetService("Selection")
local sceneElement = roact.Component:extend("SceneElement")

-- What an object is and where it belongs. They are shown as attributes, but changing them from there
-- would break the object: its id is how the scene and the environments find it
local readOnly = {
	Id = true,
	ClassName = true,
	ClassNameHistory = true,
	Scene = true,
	Count = true,
	Instance = true,
	Name = true,
}

local function isInternal(index)
	return typeof(index) == "string" and index:sub(1, 2) == "__"
end

-- An attribute of the instance was changed, by this user or by anybody in a shared session. It is only
-- taken when it is a value that the property can hold
local function onAttributeChanged(object, instance, attribute)
	local current = rawget(object, attribute)
	if rawget(object, "Instance") ~= instance or isInternal(attribute) then
		return
	end

	local value = instance:GetAttribute(attribute)
	if value == current then
		return
	end

	local isValid = current ~= nil and not readOnly[attribute] and typeof(value) == typeof(current)
	if not isValid then
		-- Back to what the object has. Removing an attribute or giving it another type is not a change
		-- of the property, and an attribute that the object does not have is not a property at all
		if current ~= nil then
			pcall(instance.SetAttribute, instance, attribute, current)
		end

		return
	end

	object[attribute] = value
end

local specialOptions = script.Parent.Parent.Menus.SpecialOptions
local specialSections = {}

for _, section in specialOptions:GetChildren() do
	specialSections[section.Name] = require(section)
end

local function isEnvironment(object)
	return object.ClassName == "Environment"
end

local function addDropdownSpace(self, object)
	local isEnv = isEnvironment(object)

	return isEnv
			and roact.createElement("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, isEnv and not self.collapsed and object.Count * 20 + 5),
			})
		or nil
end

local function addDropbox(self, distance)
	local object = self.props.object
	local update = self.props.update

	local isEnv = isEnvironment(object)
	if not isEnv then
		return
	end

	local elements = {}
	for id, element in pairs(object.Content) do
		if typeof(element) ~= "table" or not element.Instance then
			-- What is left of an object that was destroyed
			object.Content[id] = nil
			object.Count = math.max(object.Count - 1, 0)
			continue
		end

		elements[id] = roact.createElement(sceneElement, {
			object = element,
			update = update,
			distance = distance,
		})
	end

	return roact.createElement("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(50, 0),
		Position = UDim2.new(-10, 0, 0, -2),
	}, {
		roact.createElement(studioComponents.VerticalCollapsibleSection, {
			HeaderText = "",
			BackgroundTransparency = 1,
			HeaderTransparency = 1,
			Collapsed = self.collapsed,
			OnToggled = self.onToggled,
		}, roact.createFragment(elements)),
	})
end

function sceneElement:init()
	local object = self.props.object
	local update = self.props.update
	local instance = object.Instance

	-- next and not a plain loop: looping over an environment gives what it holds, not its properties
	for index, value in next, object do
		-- Fields starting with "__" are internal state of the engine, not properties to edit
		if index ~= "Instance" and index ~= "Name" and not isInternal(index) then
			pcall(instance.SetAttribute, instance, index, value)
		end
	end

	self.connections = {
		instance.AttributeChanged:Connect(function(attribute)
			onAttributeChanged(object, instance, attribute)
		end),

		instance:GetPropertyChangedSignal("Parent"):Connect(function()
			if instance.Parent == nil and rawget(object, "Instance") == instance then
				handleRemoval(object, instance, update)
			end
		end),
	}

	function self.rename(text)
		if object.ClassName == "Camera" then
			return
		end

		object:SetName(text)
	end

	function self.onClick()
		selection:Set({ instance })
	end

	function self.onToggled()
		self.collapsed = not self.collapsed
		update()
	end

	function self.onRightClick()
		for className, section in specialSections do
			if not object:IsA(className) then
				continue
			end

			section:load(menus.ElementOptions)
		end

		local result = menus.ElementOptions:ShowAsync()
		if not result then
			return update()
		end

		for className, section in specialSections do
			if not section:has(result and result.Text) then
				continue
			end

			return update(section:execute(object, result.Text))
		end

		result = result.Text

		local objects = space.CurrentScene.Objects
		if not objects or not rawget(object, "Id") then
			-- The scene was closed, or the object destroyed, while the menu was open
			return update()
		end

		local env = objects:FindByName(result)
		local canBeMoved = env
			and not isEnvironment(object)
			and not env:HasOne(object.Id)
			and objects.Content[object.Id]

		if result == "Clone" then
			local clon = object:Clone()
			clon:SetScene(space.CurrentScene)
		elseif result == "Delete" and isEnvironment(object) then
			-- Its objects are taken first: destroying them while going through the environment
			-- would change the list that is being read
			local members = {}
			for _, member in next, object.Content do
				if typeof(member) == "table" and rawget(member, "Id") then
					table.insert(members, member)
				end
			end

			for _, member in members do
				pcall(member.Destroy, member)
			end

			object:Destroy()
		elseif result == "Delete" then
			-- An environment made by the user would keep what is left of the object
			for _, cEnv in next, objects.Content do
				if typeof(cEnv) == "table" and isEnvironment(cEnv) and cEnv.Content[object.Id] == object then
					cEnv:RemoveOne(object.Id)
				end
			end

			object:Destroy()
		elseif result == "Scene" then
			for _, cEnv in space.CurrentScene.Objects do
				if not isEnvironment(cEnv) then
					continue
				end

				for id, element in cEnv.Content do
					if element ~= object then
						continue
					end

					cEnv:RemoveOne(id)
					break
				end
			end
		elseif canBeMoved then
			env:AddOne(object, object.Id)
		end

		return update()
	end
end

function sceneElement:willUnmount()
	for _, connection in self.connections or {} do
		connection:Disconnect()
	end
end

function sceneElement:render()
	local object = self.props.object
	local distance = self.props.distance or 0

	local isEnv = isEnvironment(object)
	local selected = false

	if selection:Get()[1] == object.Instance then
		selected = true
	end

	return roact.createFragment({
		roact.createElement(studioComponents.Button, {
			Text = "",
			BackgroundColorStyle = Enum.StudioStyleGuideColor.Item,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 20),
			Selected = selected,
			OnActivated = self.onClick,
			[roact.Event.MouseButton2Click] = self.onRightClick,
		}, {
			roact.createElement("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				FillDirection = Enum.FillDirection.Horizontal,
			}),
			roact.createElement("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(isEnv and distance + 50 or distance, 1),
			}),
			roact.createElement("ImageLabel", {
				BackgroundTransparency = 1,
				ResampleMode = Enum.ResamplerMode.Pixelated,
				Image = icons[object.ClassName],
				Size = UDim2.new(0.1, 0, 0, 20),
			}, {
				roact.createElement("UIAspectRatioConstraint"),
			}),
			roact.createElement("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(0, 5, 0, 20),
			}, {
				addDropbox(self, distance),
			}),
			roact.createElement(studioComponents.TextInput, {
				Disabled = not selected,
				mainModifier = Enum.StudioStyleGuideModifier.Default,
				BackgroundTransparency = 1,
				OnChanged = self.rename,
				Text = self.props.name or object.Name,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(0.9, 0, 0, 20),
			}),
		}),
		addDropdownSpace(self, object),
	})
end

return sceneElement
