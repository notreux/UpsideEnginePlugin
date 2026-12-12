local uePlugin = script.Parent.Parent

local packages = uePlugin.DevPackages
local appData = uePlugin.AppData

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)
local persistence = require(uePlugin.Util.persistence)

local icons = require(appData.Icons)
local space = require(appData.Space)

local CONFIRM_TIME = 3
local RENAME_TIME = 0.8

-- Not a PureComponent: what it shows depends on which scene is open and on who is editing, and none of
-- that comes in its props
local scene = roact.Component:extend("Scene")

function scene:init()
	self.mounted = true
	self.renameNonce = 0
	self.deleteNonce = 0
	self:setState({
		confirmDelete = false,
	})

	-- The scenes are loaded again when somebody else changes them, so the scene of this element is
	-- always taken from its props and never kept
	function self.rename(text)
		local upsideScene = self.props.scene
		if upsideScene.Name == text or not persistence.renameScene(upsideScene, text) then
			return
		end

		self.renameNonce += 1
		local nonce = self.renameNonce

		task.delay(RENAME_TIME, function()
			if nonce ~= self.renameNonce or text == "" then
				return
			end

			persistence.commitName(upsideScene)
		end)
	end

	function self.delete()
		self.deleteNonce += 1
		local nonce = self.deleteNonce

		if not self.state.confirmDelete then
			-- Deleting a scene cannot be undone, so it takes a second click
			self:setState({ confirmDelete = true })
			task.delay(CONFIRM_TIME, function()
				if self.mounted and nonce == self.deleteNonce then
					self:setState({ confirmDelete = false })
				end
			end)

			return
		end

		self:setState({ confirmDelete = false })
		task.spawn(persistence.deleteScene, self.props.scene)
	end

	function self.toggle()
		local upsideScene = self.props.scene
		if space.CurrentScene.Id == upsideScene.Id then
			task.spawn(persistence.close)
		elseif space.CurrentScene.Id == nil then
			task.spawn(persistence.open, upsideScene)
		end
	end
end

function scene:willUnmount()
	self.mounted = false
end

function scene:render()
	local object = self.props.scene
	local isOpen = space.CurrentScene.Id == object.Id
	local isOtherOpen = space.CurrentScene.Id ~= nil and not isOpen
	local disabled = not persistence.canEdit() or persistence.isBusy()

	return roact.createElement(studioComponents.Button, {
		Text = "",
		BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
		Size = UDim2.fromOffset(200, 200),
		Selected = isOpen,
	}, {
		roact.createElement("UIAspectRatioConstraint", {}),
		roact.createElement("ImageLabel", {
			Image = icons.Scene,
			ResampleMode = Enum.ResamplerMode.Pixelated,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.3),
			Size = UDim2.fromScale(0.4, 0.4),
		}),

		roact.createElement(studioComponents.TextInput, {
			PlaceholderText = "Name...",
			Text = object.Name,
			letterLimit = 12,
			Disabled = disabled,
			Position = UDim2.fromScale(0.1, 0.55),
			Size = UDim2.fromScale(0.8, 0.15),
			OnChanged = self.rename,
		}),

		roact.createElement(studioComponents.Button, {
			Text = if isOpen then "Close" else "Open",
			Disabled = disabled or isOtherOpen,
			Position = UDim2.fromScale(0.1, 0.7),
			Size = UDim2.fromScale(0.4, 0.2),
			OnActivated = self.toggle,
		}),

		roact.createElement(studioComponents.Button, {
			Text = if self.state.confirmDelete then "Sure?" else "Delete",
			Disabled = disabled,
			Position = UDim2.fromScale(0.5, 0.7),
			Size = UDim2.fromScale(0.4, 0.2),
			OnActivated = self.delete,
		}),
	})
end

return scene
