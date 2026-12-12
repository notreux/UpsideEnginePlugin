local packages = script.Parent.Parent.DevPackages
local components = script.Parent.Parent.Components
local appData = script.Parent.Parent.AppData
local classes = script.Parent.Parent.Classes
local util = script.Parent.Parent.Util

local roact = require(packages.Roact)
local studioComponents = require(packages.StudioComponents)

local persistence = require(util.persistence)
local menus = require(script.Parent.Parent.Menus)

local window = require(classes.Window)
local sceneObject = require(components.Scene)

local sceneManager = window.new("Scene Manager")
local space = require(appData.Space)

local TOOLBAR_HEIGHT = 40
local NOTICE_HEIGHT = 60
local CONFIRM_TIME = 3

local unlockNonce = 0
sceneManager.confirmUnlock = false
sceneManager.pendingBackup = nil

local function onNewScene()
	task.spawn(persistence.createScene)
end

local function onBackups()
	local menu = menus.Backups
	local backups = persistence.getBackups()
	if not menu or #backups == 0 then
		return
	end

	menu:Clear()
	for _, backup in backups do
		menu:AddNewAction(tostring(math.random()), backup.Label)
	end

	local result = menu:ShowAsync()
	for _, backup in backups do
		if result and result.Text == backup.Label then
			sceneManager.pendingBackup = backup
			sceneManager:update()
		end
	end
end

local function onRestore()
	local backup = sceneManager.pendingBackup
	sceneManager.pendingBackup = nil

	if backup then
		task.spawn(persistence.restoreBackup, backup.Key)
	end
end

local function onCancelRestore()
	sceneManager.pendingBackup = nil
	sceneManager:update()
end

local function onDismiss()
	persistence.notice = nil
	sceneManager:update()
end

local function onUnlock()
	unlockNonce += 1
	local nonce = unlockNonce

	if not sceneManager.confirmUnlock then
		sceneManager.confirmUnlock = true
		sceneManager:update()

		task.delay(CONFIRM_TIME, function()
			if nonce == unlockNonce then
				sceneManager.confirmUnlock = false
				sceneManager:update()
			end
		end)

		return
	end

	sceneManager.confirmUnlock = false
	persistence.unlock()
end

local function createNotice(text)
	return roact.createElement("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, TOOLBAR_HEIGHT),
		Size = UDim2.new(0.95, 0, 0, NOTICE_HEIGHT - 5),
	}, {
		roact.createElement(studioComponents.Label, {
			Text = text,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextColorStyle = Enum.StudioStyleGuideColor.WarningText,
			Size = UDim2.new(1, -30, 1, 0),
		}),
		roact.createElement(studioComponents.Button, {
			Text = "x",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(25, 25),
			OnActivated = onDismiss,
		}),
	})
end

local function createLocked(top)
	local editor = persistence.getEditorName() or "Another user"
	return roact.createElement("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, top),
		Size = UDim2.new(0.95, 0, 1, -(top + 5)),
	}, {
		roact.createElement(studioComponents.Label, {
			Text = editor
				.. " is editing the scenes now. You can still edit the current scene by changing an object's attributes in Roblox Explorer.\n\nIf they are not editing anymore, unlock the scenes.",
			Size = UDim2.new(1, 0, 1, -35),
			TextWrapped = true,
		}),
		roact.createElement(studioComponents.Button, {
			Text = if sceneManager.confirmUnlock then "Click again to unlock" else "Unlock",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromOffset(160, 25),
			OnActivated = onUnlock,
		}),
	})
end

local function createRestore(top, backup)
	return roact.createElement("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, top),
		Size = UDim2.new(0.95, 0, 1, -(top + 5)),
	}, {
		roact.createElement(studioComponents.Label, {
			Text = "Restore the backup of "
				.. backup.Label
				.. "?\n\nIt replaces the scenes that are stored now, which become the most recent backup.",
			Size = UDim2.new(1, 0, 1, -35),
			TextWrapped = true,
		}),
		roact.createElement(studioComponents.Button, {
			Text = "Restore",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(0.5, -5, 1, 0),
			Size = UDim2.fromOffset(110, 25),
			OnActivated = onRestore,
		}),
		roact.createElement(studioComponents.Button, {
			Text = "Cancel",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0.5, 5, 1, 0),
			Size = UDim2.fromOffset(110, 25),
			OnActivated = onCancelRestore,
		}),
	})
end

function sceneManager:create()
	local canEdit = persistence.canEdit()
	local isBusy = persistence.isBusy()
	local hasOpenScene = space.CurrentScene.Id ~= nil
	local notice = persistence.notice
	local top = TOOLBAR_HEIGHT + (if notice then NOTICE_HEIGHT else 0)

	local scenes = {}
	for id, scene in space.Scenes do
		if typeof(scene) == "table" and scene.Id ~= nil then
			scenes[id] = roact.createElement(sceneObject, {
				scene = scene,
			})
		end
	end

	local content
	if self.pendingBackup then
		content = createRestore(top, self.pendingBackup)
	elseif canEdit or isBusy then
		content = roact.createElement(studioComponents.ScrollFrame, {
			Size = UDim2.new(0.95, 0, 1, -(top + 5)),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, top),
			ScrollingDirection = Enum.ScrollingDirection.Y,
			BorderSizePixel = 0,
			Layout = {
				ClassName = "UIGridLayout",
				CellPadding = UDim2.fromOffset(5, 5),
				CellSize = UDim2.fromOffset(110, 110),
			},
		}, scenes)
	else
		content = createLocked(top)
	end

	return {
		toolbar = {
			roact.createElement(studioComponents.Button, {
				Text = "New Scene",
				BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(110, 25),
				Disabled = not canEdit or isBusy,
				OnActivated = onNewScene,
			}),
			roact.createElement(studioComponents.Button, {
				Text = "Backups",
				BorderColorStyle = Enum.StudioStyleGuideColor.InputFieldBorder,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(80, 25),
				Disabled = not canEdit or isBusy or hasOpenScene or #persistence.getBackups() == 0,
				OnActivated = onBackups,
			}),
		},
		content = {
			notice = if notice then createNotice(notice) else nil,
			content = content,
		},
	}
end

return sceneManager
