local uePlugin = script.Parent.Parent
local packages = uePlugin.DevPackages

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)

local tileElement = roact.PureComponent:extend("TileElement")

function tileElement:init()
	local data = self.props.data
	local savedTiles = self.props.savedTiles
	local tileEditor = self.props.tileEditor

	function self.rename(text)
		if text == "" then
			return
		end
		savedTiles[text] = data
		savedTiles[data.name] = nil

		data.name = text
		tileEditor:update()
	end

	function self.load()
		tileEditor.tileName = data.name
		tileEditor.imageId = data.imageId
		tileEditor.canCollide = data.canCollide
		tileEditor.cropEnabled = data.cropEnabled
		tileEditor.zIndex = data.zIndex
		tileEditor.size = data.size
		tileEditor.cropData = data.cropData
		tileEditor:update()
	end

	function self.delete()
		savedTiles[data.name] = nil
		tileEditor:update()
	end
end

function tileElement:render()
	local data = self.props.data
	local disabled = self.props.Disabled

	return studioComponents.withTheme(function(theme)
		return roact.createElement(studioComponents.Button, {
			Text = "",
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(200, 200),
		}, {
			roact.createElement("UIAspectRatioConstraint", {}),
			roact.createElement("ImageLabel", {
				Image = data.imageId,
				ResampleMode = Enum.ResamplerMode.Pixelated,
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.3),
				Size = UDim2.fromScale(0.4, 0.4),
				ImageRectOffset = data.cropData.position,
				ImageRectSize = data.cropData.size,
			}),

			roact.createElement(studioComponents.TextInput, {
				PlaceholderText = "Name...",
				Text = data.name,
				letterLimit = 12,
				Position = UDim2.fromScale(0.1, 0.55),
				Size = UDim2.fromScale(0.8, 0.15),
				OnChanged = self.rename,
				Disabled = disabled,
			}),

			roact.createElement(studioComponents.Button, {
				Text = "Load",
				Position = UDim2.fromScale(0.1, 0.7),
				Size = UDim2.fromScale(0.4, 0.2),
				OnActivated = self.load,
				Disabled = disabled,
			}),

			roact.createElement(studioComponents.Button, {
				Text = "Delete",
				Position = UDim2.fromScale(0.5, 0.7),
				Size = UDim2.fromScale(0.4, 0.2),
				OnActivated = self.delete,
				Disabled = disabled,
			}),
		})
	end)
end

return tileElement
