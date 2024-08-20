local uePlugin = script.Parent.Parent
local devPackages = uePlugin.DevPackages

local roact = require(devPackages.Roact)
local studioComponents = require(devPackages.StudioComponents)

local space = require(script.Parent.Parent.AppData.Space)
local store = require(script.Parent.Store)
local widget = require(uePlugin.Components.Widget)
local window = {}
window.__index = window

local function createToolbar(elements)
	local toolbarEnabled = elements and #elements > 0 or 0
	return {
		roact.createElement("Folder", {}, {
			studioComponents.withTheme(function(theme)
				return toolbarEnabled
						and roact.createElement("Frame", {
							BorderColor3 = theme:GetColor(Enum.StudioStyleGuideColor.InputFieldBorder),
							BackgroundColor3 = theme:GetColor(Enum.StudioStyleGuideColor.MainBackground),
							AnchorPoint = Vector2.new(0.5, 0),
							Position = UDim2.fromScale(0.5, 0),
							Size = UDim2.new(1, 0, 0, 20.5),
						})
					or nil
			end),
		}),
		roact.createElement("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(0.95, 0, 0, 40),
		}, {
			roact.createFragment(elements),
			roact.createElement("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 5),
			}),
		}),
	}
end

function window.new(title)
	local update = Instance.new("BindableEvent")
	local store = store.new()

	local function onClosed()
		store:set("enabled", false)
	end

	return setmetatable({
		title = title,
		windowSize = Vector2.new(300, 300),
		onUpdate = update.Event,
		store = store,
		onClosed = onClosed,
		update = function(message)
			space.Message = message
			update:Fire()
		end,
	}, window)
end

function window:render()
	local elements = self:create()

	return roact.createElement(widget, {
		Title = self.title,
		Store = self.store,
		FloatingWindowSize = self.windowSize,
		MinimumWindowSize = self.windowSize,
		OnClosed = self.onClosed,
	}, {
		roact.createFragment(createToolbar(elements.toolbar)),
		roact.createFragment(elements.content),
	})
end

return window
