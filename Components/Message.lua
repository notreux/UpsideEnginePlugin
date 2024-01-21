local uePlugin = script.Parent.Parent
local packages = uePlugin.DevPackages
local appData = uePlugin.AppData

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)

local icons = require(appData.Icons)
local message = roact.Component:extend("Message")

function message:render()
	local props = self.props
	return roact.createElement("Folder", {}, {
		roact.createElement(studioComponents.Background, {
			Size = UDim2.new(1, 0, 0, 35),
		}, {
			roact.createElement("ImageLabel", {
				BackgroundTransparency = 1,
				Image = icons.Scene,
				ResampleMode = Enum.ResamplerMode.Pixelated,
				Position = UDim2.new(),
				Size = UDim2.fromOffset(35, 35),
			}, {
				roact.createElement("UIAspectRatioConstraint"),
			}),
			roact.createElement(studioComponents.Label, {
				Text = props.Text,
				Position = UDim2.fromOffset(50, 0),
				Size = UDim2.new(1, -50, 0, 35),
			}),
		}),
	})
end

return message
