local packages = script.Parent.Parent.DevPackages
local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)
local widget = roact.PureComponent:extend("Widget")

function widget:render()
	return roact.createElement(studioComponents.Widget, {
		Title = self.props.Title,
		Id = self.props.Title,
		Store = self.props.Store,
		OnClosed = self.props.OnClosed,
		FloatingWindowSize = self.props.FloatingWindowSize,
		MinimumWindowSize = self.props.MinimumWindowSize,
	}, self.props[roact.Children])
end

return widget
