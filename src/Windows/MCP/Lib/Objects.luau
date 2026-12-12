-- The objects of a scene that are not tiles: finding them, telling what they are and changing them
local upsideEnginePlugin = script.Parent.Parent.Parent.Parent
local packages = upsideEnginePlugin.DevPackages
local engineProperties = require(packages.upsideengine.AppData.Properties)
local icons = require(upsideEnginePlugin.AppData.Icons)
local creatable = require(upsideEnginePlugin.Menus.CreateObject)
local upsideObject = require(upsideEnginePlugin.Classes.UpsideObject)
local getOffset = require(upsideEnginePlugin.Util.getOffset)

local editor = require(script.Parent.Editor)
local tiles = require(script.Parent.Tiles)
local values = require(script.Parent.Values)

local objects = {}

-- What an object is and where it belongs: changing any of it would break the object
local readOnly = {
	Id = true,
	ClassName = true,
	ClassNameHistory = true,
	Scene = true,
	Count = true,
	Instance = true,
	Name = true,
}

-- What the engine works out while the game runs. It is not stored, so it is not shown either
local unstored = {}
for _, name in engineProperties.NonReplicable do
	unstored[name] = true
end

-- The properties of the instance of an object that the engine stores. Any other would be lost the next
-- time the scene is loaded
local instanceProperties = table.clone(engineProperties.Instance)
for _, name in { "Visible", "AnchorPoint", "BackgroundTransparency", "BackgroundColor3", "ClipsDescendants" } do
	table.insert(instanceProperties, name)
end
for _, name in { "SoundId", "Volume", "Looped", "PlaybackSpeed" } do
	table.insert(instanceProperties, name)
end

local isStored = {}
for _, name in instanceProperties do
	isStored[name] = true
end

local function isProperty(index: any): boolean
	return typeof(index) == "string" and index:sub(1, 2) ~= "__" and not readOnly[index] and not unstored[index]
end

local function getInstance(object): Instance?
	local instance = rawget(object, "Instance")
	return if typeof(instance) == "Instance" then instance else nil
end

local function isEnvironment(object): boolean
	return object.ClassName == "Environment"
end

export type Entry = { object: any, environment: string? }

-- Every object of the scene but its tiles, with the environment that holds it if one does
function objects.list(scene): { Entry }
	local holder = {}
	for _, env in next, scene.Objects.Content do
		if typeof(env) ~= "table" or not rawget(env, "Id") or not isEnvironment(env) then
			continue
		end

		local isTiles = tiles.isTileEnv(env)
		for _, member in next, env.Content do
			if typeof(member) == "table" and rawget(member, "Id") then
				holder[member.Id] = if isTiles then false else env.Name
			end
		end
	end

	local found = {}
	for _, object in next, scene.Objects.Content do
		-- What is left of a destroyed object has no id
		if typeof(object) ~= "table" or not rawget(object, "Id") then
			continue
		elseif tiles.isTileEnv(object) or holder[object.Id] == false then
			continue
		end

		table.insert(found, { object = object, environment = holder[object.Id] or nil })
	end

	table.sort(found, function(a, b)
		local nameA, nameB = tostring(a.object.Name), tostring(b.object.Name)
		return if nameA ~= nameB then nameA < nameB else a.object.Id < b.object.Id
	end)

	return found
end

-- By its id, or by its name when only one object has it
function objects.find(scene, reference: any, what: string?): Entry
	editor.text(reference, what or "object")

	local named = {}
	for _, entry in objects.list(scene) do
		if entry.object.Id == reference then
			return entry
		elseif entry.object.Name == reference then
			table.insert(named, entry)
		end
	end

	if #named == 1 then
		return named[1]
	elseif #named > 1 then
		local ids = {}
		for _, entry in named do
			table.insert(ids, entry.object.Id)
		end

		return editor.fail(
			('%d objects are named "%s". Use the id of the one you mean: %s'):format(#named, reference, table.concat(ids, ", "))
		)
	end

	return editor.fail(('There is no object named "%s" in the scene. get_scene lists its objects'):format(reference))
end

function objects.brief(entry: Entry)
	local object = entry.object
	local instance = getInstance(object)
	local result = {
		id = object.Id,
		name = object.Name,
		class_name = object.ClassName,
		environment = entry.environment,
	}

	if instance and instance:IsA("GuiObject") then
		local position, size = instance.Position, instance.Size
		result.x, result.y = position.X.Offset, position.Y.Offset

		-- A size in parts of the screen says nothing in pixels: get_objects gives it whole
		if size.X.Scale == 0 and size.Y.Scale == 0 then
			result.width, result.height = size.X.Offset, size.Y.Offset
		end
	end

	if isEnvironment(object) then
		result.objects = object.Count
	end

	return result
end

-- Some objects told briefly, in the order they are given in: whoever asked for them goes through
-- the answer in the order of the request
function objects.briefs(scene, wanted: { any })
	local entries = {}
	for _, entry in objects.list(scene) do
		entries[entry.object] = entry
	end

	local found, told = {}, {}
	for _, object in wanted do
		local entry = entries[object]
		if entry and not told[object] then
			told[object] = true
			table.insert(found, objects.brief(entry))
		end
	end

	return found
end

function objects.detail(entry: Entry)
	local object = entry.object
	local result = objects.brief(entry)

	local properties = {}
	for index, value in next, object do
		local written = if isProperty(index) then values.toJson(value) else nil
		if written ~= nil then
			properties[index] = written
		end
	end
	result.properties = properties

	local tags = {}
	for tag, has in next, (if typeof(rawget(object, "Tags")) == "table" then object.Tags else {}) do
		if has and typeof(tag) == "string" then
			table.insert(tags, tag)
		end
	end
	table.sort(tags)
	result.tags = tags

	local instance = getInstance(object)
	if instance then
		local shown = { ClassName = instance.ClassName }
		for _, property in instanceProperties do
			local readable, value = pcall(function()
				return (instance :: any)[property]
			end)

			local written = if readable then values.toJson(value) else nil
			if written ~= nil then
				shown[property] = written
			end
		end

		result.instance = shown
	end

	return result
end

local function findEnvironment(scene, name: string)
	for _, entry in objects.list(scene) do
		if isEnvironment(entry.object) and entry.object.Name == name then
			return entry.object
		end
	end

	return nil
end

local function leaveEnvironments(scene, object)
	for _, env in next, scene.Objects.Content do
		local holds = typeof(env) == "table" and rawget(env, "Id") and isEnvironment(env) and env.Content[object.Id] == object
		if holds and not tiles.isTileEnv(env) then
			env:RemoveOne(object.Id)
		end
	end
end

-- What has to be done to make an object what was asked, and what of it cannot be done. Nothing is
-- changed here: the steps are run only when the whole request can be done
function objects.plan(scene, object, asked, what: string): ({ () -> () }, { string })
	local steps, problems = {}, {}
	local instance = getInstance(object)

	local function problem(message: string)
		table.insert(problems, what .. ": " .. message)
	end

	if asked.name ~= nil then
		if typeof(asked.name) ~= "string" or asked.name == "" then
			problem("name has to be a text")
		elseif asked.name ~= object.Name then
			-- Not when it is the name it has: the engine would forget the object by that name
			table.insert(steps, function()
				object:SetName(asked.name)
			end)
		end
	end

	local place = { x = asked.x, y = asked.y, width = asked.width, height = asked.height }
	if next(place) ~= nil then
		local isValid = true
		for field, value in place do
			if typeof(value) ~= "number" or value ~= value then
				problem(field .. " has to be a number")
				isValid = false
			end
		end

		if not (instance and instance:IsA("GuiObject")) then
			problem(("a %s has no position or size"):format(tostring(object.ClassName)))
		elseif isValid then
			table.insert(steps, function()
				local position, size = instance.Position, instance.Size
				instance.Position = UDim2.new(
					position.X.Scale,
					place.x or position.X.Offset,
					position.Y.Scale,
					place.y or position.Y.Offset
				)
				instance.Size = UDim2.new(
					size.X.Scale,
					place.width or size.X.Offset,
					size.Y.Scale,
					place.height or size.Y.Offset
				)
			end)
		end
	end

	if asked.properties ~= nil and typeof(asked.properties) ~= "table" then
		problem("properties has to be an object")
	end

	for index, written in (if typeof(asked.properties) == "table" then asked.properties else {}) do
		local current = if isProperty(index) then rawget(object, index) else nil
		if current == nil or typeof(current) == "table" then
			problem(("%s is not a property of a %s that can be changed"):format(tostring(index), tostring(object.ClassName)))
			continue
		end

		local isValid, value = values.fromJson(written, current)
		if not isValid then
			problem(("%s: %s"):format(index, value))
			continue
		end

		table.insert(steps, function()
			object[index] = value

			-- The plugin shows the properties as attributes of the instance
			if instance then
				pcall(instance.SetAttribute, instance, index, value)
			end
		end)
	end

	if asked.instance ~= nil and typeof(asked.instance) ~= "table" then
		problem("instance has to be an object")
	end

	for index, written in (if typeof(asked.instance) == "table" then asked.instance else {}) do
		local readable, current = pcall(function()
			return (instance :: any)[index]
		end)

		if not instance or not isStored[index] or not readable then
			problem(("%s is not a property of its instance that is stored"):format(tostring(index)))
			continue
		end

		local isValid, value = values.fromJson(written, current)
		if not isValid then
			problem(("%s: %s"):format(index, value))
			continue
		end

		table.insert(steps, function()
			(instance :: any)[index] = value
		end)
	end

	if asked.tags ~= nil then
		local isValid = typeof(asked.tags) == "table"
		for _, tag in (if isValid then asked.tags else {}) do
			isValid = isValid and typeof(tag) == "string" and tag ~= ""
		end

		if not isValid then
			problem("tags has to be a list of texts")
		else
			table.insert(steps, function()
				local wanted = {}
				for _, tag in asked.tags do
					wanted[tag] = true
				end

				for tag in table.clone(object.Tags) do
					if not wanted[tag] then
						object:RemoveTag(tag)
					end
				end

				for tag in wanted do
					object:AddTag(tag)
				end
			end)
		end
	end

	if asked.environment ~= nil then
		local env = if typeof(asked.environment) == "string" and asked.environment ~= ""
			then findEnvironment(scene, asked.environment)
			else nil

		if typeof(asked.environment) ~= "string" then
			problem("environment has to be the name of an environment, or an empty text for none")
		elseif isEnvironment(object) then
			problem("an environment cannot be inside another one")
		elseif asked.environment ~= "" and not env then
			problem(('there is no environment named "%s"'):format(asked.environment))
		else
			table.insert(steps, function()
				leaveEnvironments(scene, object)
				if env and not env:HasOne(object.Id) then
					env:AddOne(object, object.Id)
				end
			end)
		end
	end

	return steps, problems
end

function objects.isCreatable(className: any): boolean
	return table.find(creatable.actions, className) ~= nil
end

function objects.getCreatable(): { string }
	return creatable.actions
end

-- A new object as the explorer makes it. It is not in the scene until join is called with it
function objects.new(scene, className: string)
	local object = upsideObject.new(className)
	local instance = object.Instance

	if instance.ClassName == "ImageLabel" then
		-- In the middle of what the user is looking at, and with something to see
		instance.Position -= getOffset(scene.Instance.GameFrame.Position)
		instance.Image = icons[className] or ""
	end

	if object.ClassName == "Particle" then
		instance.Visible = false
	end

	return object
end

function objects.join(scene, object)
	object:SetScene(scene)
end

-- As the explorer deletes an object
function objects.remove(scene, object)
	if isEnvironment(object) then
		-- Its objects are taken first: destroying them while going through the environment would
		-- change the list that is being read
		local members = {}
		for _, member in next, object.Content do
			if typeof(member) == "table" and rawget(member, "Id") then
				table.insert(members, member)
			end
		end

		for _, member in members do
			pcall(member.Destroy, member)
		end
	else
		leaveEnvironments(scene, object)
	end

	object:Destroy()
end

return objects
