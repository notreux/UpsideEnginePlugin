local uePlugin = script.Parent.Parent
local packages = uePlugin.DevPackages

local tilePalette = require(uePlugin.Windows.TilePalette)
local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)

local tilemapElement = roact.PureComponent:extend("TilemapElement")

function tilemapElement:init()
	local data = self.props.data
	local savedTiles = self.props.savedTiles
	local tilemapEditor = self.props.tileEditor

	function self.rename(text)
		if text == "" then
			return
		end

		data.name = text
	end

	function self.load()
		tilemapEditor.tilemapName = data.name
		tilemapEditor.imageId = data.imageId
		tilemapEditor.tileSize = data.tileSize
		tilemapEditor.tilemapScale = data.tilemapScale

		tilePalette.tileSize = data.tileSize
		tilemapEditor:update()

		if tilePalette.store:get("enabled") then
			tilePalette:open(data.imageId)
		end
	end

	function self.delete()
		savedTiles[data.imageId] = nil
		tilemapEditor:update()
	end
end

function tilemapElement:render()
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

return tilemapElement
