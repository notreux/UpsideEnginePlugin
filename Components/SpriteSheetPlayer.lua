local uePlugin = script.Parent.Parent
local packages = uePlugin.DevPackages

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)
local SpriteSheetPlayer = roact.Component:extend("SpriteSheetPlayer")

local function createSection(name, Y, component)
	return roact.createElement("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.fromOffset(15, Y),
	}, {
		roact.createElement("UIListLayout", {
			Padding = UDim.new(0, 5),
			SortOrder = Enum.SortOrder.Name,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			FillDirection = Enum.FillDirection.Horizontal,
		}),
		roact.createElement(studioComponents.Label, {
			Position = UDim2.fromScale(15, 0),
			Size = UDim2.fromOffset(75, 20),
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = name,
		}),
		component,
	})
end

function SpriteSheetPlayer:init()
	local props = self.props
	local object = props.Object
	self.Name = props.Name
	self.Url = props.Url
	self.XAxe = props.XAxe
	self.YAxe = props.YAxe

	function self.update()
		object:SetSpriteSheet(self.Name, self.Url, Vector2.new(self.XAxe, self.YAxe))
	end

	function self.setUrl(text)
		object.Sprites[self.Name] = nil
		self.Url = text
		self.update()
	end

	function self.setName(text)
		object.Sprites[self.Name] = nil
		self.Name = text
		self.update()
	end

	function self.setXAxe(x)
		self.XAxe = tonumber(x)
		self.update()
	end

	function self.setYAxe(y)
		self.YAxe = tonumber(y)
		self.update()
	end

	function self.play()
		object:Play(self.Name)
		props.Update()
	end

	function self.stop()
		object:Stop()
		props.Update()
	end

	function self.delete()
		object.Sprites[self.Name] = nil
		props.Update()
	end
end

function SpriteSheetPlayer:render()
	local props = self.props
	local object = props.Object

	local x = self.XAxe
	local y = self.YAxe
	object:SetSpriteSheet(self.Name, self.Url, Vector2.new(self.XAxe, self.YAxe))

	return roact.createElement(studioComponents.Button, {
		Text = "",
		BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
		Size = UDim2.fromOffset(220, 150),
	}, {
		roact.createElement("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 25),
		}),
		createSection(
			"URL",
			15,
			roact.createElement(studioComponents.TextInput, {
				PlaceholderText = "URL...",
				Text = self.Url,
				letterLimit = 12,
				Size = UDim2.fromOffset(100, 20),
				OnChanged = self.setUrl,
			})
		),
		createSection(
			"Name",
			40,
			roact.createElement(studioComponents.TextInput, {
				PlaceholderText = "Name...",
				Text = self.Name,
				letterLimit = 15,
				Size = UDim2.fromOffset(100, 20),
				OnChanged = self.setName,
			})
		),
		createSection(
			"Frames in X Axe",
			70,
			roact.createElement(studioComponents.TextInput, {
				PlaceholderText = x,
				Text = x,
				letterLimit = 2,
				Size = UDim2.fromOffset(20, 20),
				OnChanged = self.setXAxe,
			})
		),
		createSection(
			"Frames in Y Axe",
			100,
			roact.createElement(studioComponents.TextInput, {
				PlaceholderText = y,
				Text = y,
				letterLimit = 2,
				Size = UDim2.fromOffset(20, 20),
				OnChanged = self.setYAxe,
			})
		),

		roact.createElement(studioComponents.Button, {
			Text = object.Active.Name == self.Name and object.IsPlaying and "Stop" or "Play",
			Position = UDim2.fromOffset(120, 70),
			Size = UDim2.fromOffset(50, 20),
			OnActivated = object.IsPlaying and self.stop or self.play,
		}),

		roact.createElement(studioComponents.Button, {
			Text = "Delete",
			Position = UDim2.fromOffset(120, 100),
			Size = UDim2.fromOffset(50, 20),
			OnActivated = self.delete,
		}),
	})
end

return SpriteSheetPlayer
