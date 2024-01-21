local packages = script.Parent.Parent.DevPackages
local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)
local widget = roact.PureComponent:extend("Widget")

function widget:render()
	return self.props.Enabled
			and roact.createElement(studioComponents.Widget, {
				Title = self.props.Title,
				Id = self.props.Title,
				Store = self.props.Store,
			}, self.props[roact.Children])
		or nil
end

return widget
