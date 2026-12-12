-- Everything that touches the stored scenes goes through here: loading, saving, who is editing and the
-- backups. The windows only ask for things and redraw when "changed" fires.
--
-- The scenes are stored in the "UpsideEngineDB" attribute of ReplicatedStorage. In a shared session
-- every person has a copy of the scenes in memory and only one of them can change them at a time: the
-- one whose id is in the "SceneEditor" attribute. Whoever does not hold it never writes, and loads the
-- scenes again when what is stored changes.
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")

local uePlugin = script.Parent.Parent
local upsideEngine = require(uePlugin.DevPackages.upsideengine)
local space = require(uePlugin.AppData.Space)
local undoWatch = require(uePlugin.Util.undoWatch)

local sceneManagerService = upsideEngine.GetService("SceneManager")
local pluginSupportService = upsideEngine.GetService("PluginSupportService")

local DATABASE = "UpsideEngineDB"
local LOCK = "SceneEditor"
local FREE = "none"

-- Attributes that mark the instances that this plugin puts in the place
local SCENE_TAG = "UpsideEngineScene"
local OWNER_TAG = "UpsideEngineOwner"

-- Kept in ServerStorage: what is in ReplicatedStorage is sent to every player of the game
local BACKUP_RECENT = "UpsideEngineBackup"
local BACKUP_DAILY = "UpsideEngineBackupDaily"
local DAMAGED = "UpsideEngineDamagedDB"

local AUTOSAVE_TIME = 30
local CHECK_TIME = 2
local CONFIRM_TIME = 0.6
local RELOAD_TIME = 0.3
local STALE_TIME = 5
local DAILY_TIME = 20 * 60 * 60
local SETTLE_TIME = 0.25

local token = space.EditorId
local userId = tonumber(token:match("^(%d+)%-")) or 0
local changed = Instance.new("BindableEvent")

local persistence = {
	changed = changed.Event,
	notice = nil,
}

local state = {
	started = false,
	synced = nil, -- what is stored, as it was when the scenes in memory were loaded or saved
	sceneCount = 0,
	busy = false,
	moving = false,
	recovering = false,
	forceReload = false,
	reloadQueued = false,
	storeQueued = false,
	seen = {}, -- everything that was stored or loaded in this session, by its fingerprint
	recoveries = {},
	staleSince = {},
	leftovers = {},
	storageSeen = false,
	screens = {},
	watchers = {},
	connections = {},
}

local function notify(message)
	persistence.notice = message
	if message then
		warn("[Upside Engine] " .. message)
	end

	changed:Fire()
end

local function getDatabase()
	return ReplicatedStorage:GetAttribute(DATABASE)
end

local function getOwner(lock)
	return typeof(lock) == "string" and tonumber(lock:match("^(%d+)%-")) or nil
end

local function isPresent(owner)
	for _, player in Players:GetPlayers() do
		if player.UserId == owner then
			return true
		end
	end

	return false
end

local isShared = undoWatch.isShared

-- Undo and redo of Studio roll back everything that changed in the place, and the attributes where the
-- scenes and their lock are kept are part of it. The scenes are not something to undo that way: they are
-- saved when they are closed and they stay saved. So what an undo brings back is put right again, and to
-- tell an undo from a save of another person two things have to be true: Studio undid or redid
-- something, and what is stored now can only come from that
local wasUndone = undoWatch.wasUndone

-- What is stored since it last changed without this session doing it, and whether an undo did that
local rollback = undoWatch.watch()

local function setSynced(database)
	state.synced = database
	rollback.clear()

	-- An undo can go back to anything that was stored since Studio was opened, however long ago
	if typeof(database) == "string" then
		state.seen[undoWatch.fingerprint(database)] = true
	end
end

local function isRolledBack(database)
	if state.forceReload or typeof(state.synced) ~= "string" or database == state.synced then
		return false
	end

	if not rollback.isUndone(database) then
		return false
	end

	-- Nothing at all, or something this session stored or loaded before. And anything else when nobody
	-- else is here to store it: that is from before this session started, as when the plugin is updated
	-- with Studio open
	return typeof(database) ~= "string"
		or database == ""
		or state.seen[undoWatch.fingerprint(database)] ~= nil
		or not isShared()
end

-- What an undo brought back is replaced with what this session has
local function putBack()
	rollback.clear()
	ReplicatedStorage:SetAttribute(DATABASE, state.synced)
end

local function count(list)
	local amount = 0
	for _ in list do
		amount += 1
	end

	return amount
end

function persistence.getLock()
	local lock = ReplicatedStorage:GetAttribute(LOCK)
	return if typeof(lock) == "string" and lock ~= "" then lock else FREE
end

function persistence.isMine()
	return persistence.getLock() == token
end

function persistence.isFree()
	return persistence.getLock() == FREE
end

function persistence.canEdit()
	local lock = persistence.getLock()
	return (lock == FREE or lock == token) and not state.recovering
end

function persistence.isBusy()
	return state.busy or state.recovering
end

-- The name of who is editing the scenes, if it is somebody else
function persistence.getEditorName()
	local lock = persistence.getLock()
	if lock == FREE or lock == token then
		return nil
	end

	local owner = getOwner(lock)
	for _, player in Players:GetPlayers() do
		if player.UserId == owner then
			return player.Name
		end
	end

	return "Another user"
end

--------------------------------------------------------------------------------------------------------
-- Instances of the scenes
--------------------------------------------------------------------------------------------------------

local function tag(instance, scene)
	instance:SetAttribute(SCENE_TAG, scene.Id)
	instance:SetAttribute(OWNER_TAG, token)
end

local function getSoundGroup(scene)
	local environment = scene.SoundEnvironment
	local group = typeof(environment) == "table" and environment.Instance
	return if typeof(group) == "Instance" then group else nil
end

-- Every scene lives in a ScreenGui of its own. It is only in the place while the scene is open, a closed
-- scene is nowhere: in a shared session what is in the place is sent to everybody
function persistence.getScreen(scene)
	local screen = state.screens[scene.Id]
	if screen and scene.Instance.Parent == screen then
		return screen
	elseif screen then
		screen:Destroy()
	end

	screen = Instance.new("ScreenGui")
	screen.IgnoreGuiInset = true
	screen.Name = scene.Name
	tag(screen, scene)

	scene.Instance.Parent = screen
	state.screens[scene.Id] = screen

	return screen
end

local function unwatch(scene)
	local watcher = state.watchers[scene.Id]
	if watcher then
		watcher:Disconnect()
		state.watchers[scene.Id] = nil
	end
end

local function hideScene(scene)
	unwatch(scene)
	state.moving = true

	local screen = state.screens[scene.Id]
	if screen then
		pcall(function()
			screen.Parent = nil
		end)
	end

	local group = getSoundGroup(scene)
	if group then
		pcall(function()
			group.Parent = nil
		end)
	end

	state.moving = false
end

local function showScene(scene)
	local screen = persistence.getScreen(scene)
	local group = getSoundGroup(scene)
	state.moving = true

	screen.Name = scene.Name
	screen.Parent = StarterGui

	if group then
		group.Name = scene.Name
		group.Parent = SoundService
	end

	state.moving = false
	unwatch(scene)

	-- If the scene leaves StarterGui and it was not this plugin, somebody deleted it or it was undone
	state.watchers[scene.Id] = screen:GetPropertyChangedSignal("Parent"):Connect(function()
		if not state.moving and space.CurrentScene == scene and screen.Parent ~= StarterGui then
			persistence.reportDamage(scene)
		end
	end)

	-- Without a waypoint here, the next undo would take the opening of the scene with it
	pcall(function()
		ChangeHistoryService:SetWaypoint("Upside Engine: open scene")
	end)
end

local function prepareScene(scene)
	pcall(function()
		scene.Instance.Lighting.Visible = false
	end)

	local group = getSoundGroup(scene)
	if group then
		pcall(function()
			group.Name = scene.Name
			tag(group, scene)
			group.Parent = nil
		end)
	end

	persistence.getScreen(scene)
end

local function dropScene(scene)
	local id = scene.Id
	hideScene(scene)
	pcall(pluginSupportService.UnloadScene, pluginSupportService, scene)

	local screen = state.screens[id]
	if screen then
		screen:Destroy()
		state.screens[id] = nil
	end
end

local function isSceneScreen(instance)
	if not instance:IsA("ScreenGui") then
		return false
	elseif instance:GetAttribute(SCENE_TAG) ~= nil then
		return true
	end

	for _, child in instance:GetChildren() do
		if child:IsA("Folder") and child:FindFirstChild("GameFrame") and child:FindFirstChild("Lighting") then
			return true
		end
	end

	return false
end

-- Whether something that a session left in the place can be removed: it is not what somebody has open
-- right now and its session is over. Nothing is removed the first time it is seen like that, it has to
-- stay that way for a while: the people of a shared session take a moment to show up when it starts,
-- and deleting the scene that somebody has open would take it from them
local function isLeftover(instance)
	local owner = instance:GetAttribute(OWNER_TAG)
	if owner == token or owner == persistence.getLock() then
		return false, false
	elseif typeof(owner) ~= "string" then
		-- Made by a version of the plugin that did not mark its instances
		return persistence.isFree() and not isShared(), false
	end

	local ownerId = getOwner(owner)
	local isOwn = ownerId ~= nil and ownerId == userId and userId ~= 0
	local shared = isShared()

	return not shared or ownerId == nil or isOwn or not isPresent(ownerId), isOwn and not shared
end

local function sweep(instance, now, seen)
	local leftover, immediately = isLeftover(instance)
	if not leftover then
		return
	end

	local since = state.leftovers[instance] or now
	seen[instance] = since

	if immediately or now - since >= STALE_TIME then
		seen[instance] = nil
		instance:Destroy()
	end
end

-- Removes what the sessions that ended badly left in the place. Only what this plugin made
local function removeLeftovers()
	local now = os.clock()
	local seen = {}

	for _, child in StarterGui:GetChildren() do
		if isSceneScreen(child) then
			sweep(child, now, seen)
		end
	end

	local names = {}
	for _, scene in sceneManagerService.Scenes do
		names[scene.Name] = true
	end

	for _, child in SoundService:GetChildren() do
		if not child:IsA("SoundGroup") or #child:GetChildren() > 0 then
			continue
		end

		if child:GetAttribute(SCENE_TAG) ~= nil or names[child.Name] then
			sweep(child, now, seen)
		end
	end

	-- Where the closed scenes were kept before
	local storage = ServerStorage:FindFirstChild("Scenes")
	if storage and storage:IsA("Folder") and not isShared() then
		for _, child in storage:GetChildren() do
			if isSceneScreen(child) then
				sweep(child, now, seen)
			end
		end

		if #storage:GetChildren() == 0 and state.storageSeen then
			storage:Destroy()
		end

		state.storageSeen = true
	end

	state.leftovers = seen
end

--------------------------------------------------------------------------------------------------------
-- Loading
--------------------------------------------------------------------------------------------------------

local function unloadScenes()
	local current = space.CurrentScene
	space.CurrentScene = {}

	if current.Id ~= nil then
		hideScene(current)
	end

	local scenes = {}
	for _, scene in sceneManagerService.Scenes do
		table.insert(scenes, scene)
	end

	for _, scene in scenes do
		dropScene(scene)
	end

	for id, screen in state.screens do
		screen:Destroy()
		state.screens[id] = nil
	end

	table.clear(sceneManagerService.Scenes)
	table.clear(sceneManagerService.ActiveScenes)
end

local function loadFrom(source)
	unloadScenes()

	local sucess, report = pcall(pluginSupportService.LoadPluginContent, pluginSupportService, source)
	if not sucess then
		report = { Success = false, Error = tostring(report), Scenes = {}, Failed = {} }
	end

	space.Scenes = sceneManagerService.Scenes
	for _, scene in space.Scenes do
		prepareScene(scene)
	end

	return report
end

local function describeFailures(report)
	local names = {}
	for _, failure in report.Failed do
		table.insert(names, tostring(failure.Name or failure.Id))
	end

	return ("%d scene(s) could not be loaded (%s). They are kept as they are stored, nothing was erased."):format(
		#names,
		table.concat(names, ", ")
	)
end

-- Loads what is stored. If it cannot be read, the damaged data is put aside and a backup is loaded
local function load()
	local database = getDatabase()
	local report = loadFrom(database)
	local message = nil

	setSynced(database)
	state.forceReload = false

	if not report.Success then
		pcall(ServerStorage.SetAttribute, ServerStorage, DAMAGED, database)
		message = "The stored scenes cannot be read (" .. tostring(report.Error) .. "). "

		local recovered = false
		for _, key in { BACKUP_RECENT, BACKUP_DAILY } do
			local backup = ServerStorage:GetAttribute(key)
			if typeof(backup) ~= "string" or backup == "" then
				continue
			end

			local backupReport = loadFrom(backup)
			if backupReport.Success and #backupReport.Scenes > 0 then
				report = backupReport
				recovered = true

				if persistence.isFree() then
					ReplicatedStorage:SetAttribute(DATABASE, backup)
					setSynced(backup)
				end

				break
			end
		end

		if not recovered then
			report = loadFrom("{}")
		end

		message ..= if recovered
			then "The last backup was loaded instead."
			else "There is no backup to load, the scenes start empty."
		message ..= ' The damaged data was kept in the "' .. DAMAGED .. '" attribute of ServerStorage.'
	elseif #report.Failed > 0 then
		message = describeFailures(report)
	end

	state.sceneCount = count(space.Scenes)
	if message then
		notify(message)
	else
		changed:Fire()
	end

	return report
end

local function isStale()
	return state.forceReload or getDatabase() ~= state.synced
end

local function scheduleReload()
	if state.reloadQueued or not state.started then
		return
	end

	state.reloadQueued = true
	task.delay(RELOAD_TIME, function()
		state.reloadQueued = false
		if not state.started then
			return
		elseif undoWatch.isUndoing() then
			-- Studio is going through its history: what is stored is looked at when it is done
			return scheduleReload()
		elseif not isStale() then
			return
		elseif state.busy or state.recovering then
			return scheduleReload()
		elseif space.CurrentScene.Id ~= nil or not persistence.isFree() then
			-- Whoever is editing is still saving, the scenes are loaded when they finish
			return
		elseif isRolledBack(getDatabase()) then
			-- An undo of Studio, not a save: what this session has is what was saved last
			putBack()
			return
		end

		load()
	end)
end

--------------------------------------------------------------------------------------------------------
-- Saving
--------------------------------------------------------------------------------------------------------

local function store()
	local sucess, saved, message = pcall(pluginSupportService.SavePluginContent, pluginSupportService, space.Scenes)
	if not sucess then
		return false, tostring(saved)
	elseif saved == false then
		return false, tostring(message)
	end

	setSynced(getDatabase())
	state.sceneCount = count(space.Scenes)

	return true, message
end

-- Stores the scenes that are in memory. It refuses when that could erase the work of somebody else:
-- when another person is editing, or when what is stored is newer than what this session has loaded
function persistence.save(options)
	local lock = persistence.getLock()
	if state.recovering then
		return false, "The scenes are being loaded again"
	elseif lock ~= FREE and lock ~= token then
		return false, "Another user is editing the scenes"
	elseif lock == FREE and isStale() then
		scheduleReload()
		return false, "The scenes were changed by another user and are being loaded again"
	elseif next(space.Scenes) == nil and state.sceneCount > 0 and not (options and options.allowEmpty) then
		return false, "There is no scene in memory, the stored ones are left untouched"
	end

	return store()
end

--------------------------------------------------------------------------------------------------------
-- Who is editing
--------------------------------------------------------------------------------------------------------

local function acquire()
	if persistence.isMine() then
		return true
	elseif not persistence.isFree() then
		return false
	end

	ReplicatedStorage:SetAttribute(LOCK, token)
	if isShared() then
		-- Two people can ask at the same time, the last one that reaches the server is the one that holds it
		task.wait(CONFIRM_TIME)
	end

	return persistence.isMine()
end

local function release()
	if persistence.isMine() then
		ReplicatedStorage:SetAttribute(LOCK, FREE)
	end
end

-- Runs something that changes the scenes while nobody else can: it takes the scenes if no scene is open,
-- starts from what is stored, and gives them back at the end
local function transaction(callback)
	if state.busy or state.recovering then
		return false
	end

	state.busy = true
	local sucess, result = pcall(function()
		if not acquire() then
			notify("Another user is editing the scenes.")
			return false
		end

		if space.CurrentScene.Id == nil and isStale() then
			load()
		end

		return callback()
	end)

	if space.CurrentScene.Id == nil then
		release()
	end

	state.busy = false
	if not sucess then
		notify("Something went wrong: " .. tostring(result))
	end

	changed:Fire()
	return sucess and result
end

function persistence.open(scene)
	local id = scene.Id
	if space.CurrentScene.Id ~= nil then
		return false
	end

	return transaction(function()
		local target = sceneManagerService.Scenes[id]
		if not target then
			notify("That scene does not exist anymore.")
			return false
		end

		persistence.notice = nil
		space.CurrentScene = target
		showScene(target)

		return true
	end)
end

function persistence.close()
	local scene = space.CurrentScene
	if scene.Id == nil or state.busy or state.recovering then
		return false
	end

	local saved, message = persistence.save()
	if not saved then
		-- Closing gives the scenes to the others, and what is not stored would be lost at the next load
		notify("The scene was not closed because it could not be saved: " .. tostring(message))
		return false
	end

	hideScene(scene)
	space.CurrentScene = {}
	release()

	if message then
		notify("Saved, but " .. message)
	else
		changed:Fire()
	end

	return true
end

function persistence.createScene()
	return transaction(function()
		local scene = upsideEngine.new("Scene")
		scene:SetName("unnamed-" .. scene.Id:sub(1, 4))

		space.Scenes = sceneManagerService.Scenes
		prepareScene(scene)

		local saved, message = persistence.save()
		if not saved then
			dropScene(scene)
			notify("The scene could not be created: " .. tostring(message))

			return false
		end

		return scene
	end)
end

-- The name changes in memory as it is typed, commitName stores it
function persistence.renameScene(scene, name)
	if not persistence.canEdit() or scene.ClassName ~= "Scene" then
		return false
	end

	scene:SetName(name)

	local screen = state.screens[scene.Id]
	if screen then
		screen.Name = name
	end

	local group = getSoundGroup(scene)
	if group then
		group.Name = name
	end

	return true
end

function persistence.commitName(scene)
	local id, name = scene.Id, scene.Name
	if id == nil or name == "" then
		return false
	end

	return transaction(function()
		local target = sceneManagerService.Scenes[id]
		if not target then
			return false
		elseif target.Name ~= name then
			-- The scenes were loaded again in between
			persistence.renameScene(target, name)
		end

		local saved, message = persistence.save()
		if not saved then
			notify("The name could not be saved: " .. tostring(message))
		end

		return saved
	end)
end

function persistence.deleteScene(scene)
	local id = scene.Id
	return transaction(function()
		local target = sceneManagerService.Scenes[id]
		if not target then
			return false
		end

		if space.CurrentScene.Id == id then
			space.CurrentScene = {}
		end

		dropScene(target)
		sceneManagerService.Scenes[id] = nil

		local saved, message = persistence.save({ allowEmpty = true })
		if not saved then
			notify("The scene was removed but it could not be saved: " .. tostring(message))
		end

		return saved
	end)
end

-- For a lock that nobody is going to release: whoever held it left, or uses a version of the plugin
-- that does not tell who it is. If its owner is still editing, their plugin takes it back
function persistence.unlock()
	if persistence.isFree() or persistence.isMine() then
		return
	end

	ReplicatedStorage:SetAttribute(LOCK, FREE)
end

-- Frees the scenes when whoever holds them is not going to: their session ended without closing the
-- scene. Their user id is in the lock, so it is known whether they are still in the place
local settleLock

local function checkLock()
	settleLock()

	local lock = persistence.getLock()
	if lock == FREE or lock == token then
		table.clear(state.staleSince)
		return
	end

	local owner = getOwner(lock)
	local shared = isShared()
	local isOwn = owner ~= nil and owner == userId and userId ~= 0
	local stale

	if owner == nil then
		-- From a version of the plugin that did not tell who it was: only when nobody else is here
		stale = not shared
	else
		stale = not shared or isOwn or not isPresent(owner)
	end

	if not stale then
		state.staleSince[lock] = nil
		return
	end

	-- A session of this same user, with nobody else here, is a session that ended. Anything else has
	-- to stay that way for a while: when a shared session starts the others take a moment to show up
	local now = os.clock()
	local since = state.staleSince[lock] or now
	state.staleSince[lock] = since

	if not (isOwn and not shared) and now - since < STALE_TIME then
		return
	end

	-- It may have changed while this was deciding
	if persistence.getLock() == lock then
		state.staleSince[lock] = nil
		ReplicatedStorage:SetAttribute(LOCK, FREE)
	end
end

-- For a session that has a scene open: whether it still holds the scenes, taking them back when the
-- lock is not its own for a reason that is not another person editing. If it is free, somebody took
-- this session for gone. If Studio just undid something, or it has the id of a session that cannot be
-- there, an undo brought an old value back
local function reclaim()
	local lock = persistence.getLock()
	if lock == token then
		return true
	end

	local owner = getOwner(lock)
	local isOwn = owner ~= nil and owner == userId and userId ~= 0
	if lock == FREE or wasUndone() or (isOwn and not isShared()) then
		ReplicatedStorage:SetAttribute(LOCK, token)
		return true
	end

	return false
end

-- Puts the lock where it belongs when it does not match what this session is doing
function settleLock()
	local scene = space.CurrentScene
	if not state.started or state.busy or state.recovering then
		return
	end

	if scene.Id == nil then
		local lock = ReplicatedStorage:GetAttribute(LOCK)
		if lock == token or lock == nil then
			-- Nothing is open and nothing is being changed: an undo of Studio brought the lock back, or
			-- took it away altogether
			ReplicatedStorage:SetAttribute(LOCK, FREE)
		end

		return
	elseif reclaim() then
		return
	end

	-- Two sessions editing would overwrite each other. The other one holds the scenes now, so this one
	-- drops what it had not saved and loads again when they are free
	hideScene(scene)
	space.CurrentScene = {}
	state.forceReload = true

	notify("Another user took the scenes while you were editing. The scene was closed, what you changed since the last save was not stored.")
end

local function onLockChanged()
	local lock = persistence.getLock()
	local scene = space.CurrentScene
	local idle = not state.busy and not state.recovering

	if scene.Id ~= nil and idle then
		if lock == FREE then
			settleLock()
		elseif lock ~= token then
			-- Studio tells that it undid something a moment after the lock changes
			task.delay(SETTLE_TIME, settleLock)
		end
	elseif lock == FREE then
		scheduleReload()
		if idle and ReplicatedStorage:GetAttribute(LOCK) == nil then
			task.delay(SETTLE_TIME, settleLock)
		end
	elseif lock == token and idle then
		task.delay(SETTLE_TIME, settleLock)
	end

	changed:Fire()
end

-- Nobody else writes while this session holds the scenes. If what is stored changes anyway (an undo of
-- Studio, or a version of the plugin that knows nothing about the lock), what is in memory is stored again
local function scheduleStore()
	if state.storeQueued or not state.started then
		return
	end

	state.storeQueued = true
	task.delay(RELOAD_TIME, function()
		state.storeQueued = false
		if not state.started or state.recovering or space.CurrentScene.Id == nil then
			return
		elseif state.busy or undoWatch.isUndoing() then
			return scheduleStore()
		elseif persistence.isMine() and getDatabase() ~= state.synced then
			store()
		end
	end)
end

local function onDatabaseChanged()
	local database = getDatabase()
	if database ~= state.synced then
		rollback.note(database)
	elseif not state.forceReload then
		return
	end

	if not persistence.isMine() then
		scheduleReload()
	elseif space.CurrentScene.Id ~= nil then
		scheduleStore()
	end
end

--------------------------------------------------------------------------------------------------------
-- When the instances of a scene are taken away
--------------------------------------------------------------------------------------------------------

function persistence.isSceneWhole(scene)
	local sucess, whole = pcall(function()
		local root = scene.Instance
		return root.Parent ~= nil and root:FindFirstChild("GameFrame") ~= nil
	end)

	return sucess and whole
end

-- The instances of a scene were removed all at once: its ScreenGui was deleted, an undo took it, or
-- another session destroyed it. The objects are still in memory with everything they had, so they are
-- stored and the scene is built again from that. Destroying the objects, which is what happens when
-- one single instance is deleted, would store an empty scene
function persistence.reportDamage(scene)
	if state.recovering or not state.started then
		return
	end

	state.recovering = true

	-- Studio tells that it undid something a moment after the instances are gone
	task.delay(SETTLE_TIME, function()
		-- And whoever keeps undoing is not done: the scene is put right once, when they stop
		while state.started and undoWatch.isUndoing() do
			task.wait(0.1)
		end

		if not state.started then
			state.recovering = false
			return
		end

		local openId = space.CurrentScene.Id
		local now = os.clock()

		table.insert(state.recoveries, now)
		while state.recoveries[1] and now - state.recoveries[1] > 60 do
			table.remove(state.recoveries, 1)
		end

		local holder = false
		local sucess, message = pcall(function()
			-- An undo takes the lock and the stored scenes back together with the instances. What this
			-- session has in memory is the good copy: it is stored before anything is loaded
			holder = openId ~= nil and reclaim()
			if holder then
				local stored, reason = store()
				if not stored then
					error("the scenes could not be stored (" .. tostring(reason) .. ")", 0)
				end
			elseif persistence.isFree() and isRolledBack(getDatabase()) then
				putBack()
			end

			load()

			local target = openId and sceneManagerService.Scenes[openId]
			if holder and target and #state.recoveries <= 3 then
				space.CurrentScene = target
				showScene(target)

				return "The instances of the scene were removed from StarterGui (deleted, undone or taken by another session). The scene was built again from its data."
			end

			release()
			return "The instances of the scene were removed from StarterGui. The scene was closed and loaded again from its data."
		end)

		state.recovering = false
		if not sucess and openId ~= nil and space.CurrentScene.Id == openId then
			-- Nothing was loaded, so nothing was lost: the scene goes back to where it was if it still can
			pcall(showScene, space.CurrentScene)
		end

		notify(if sucess then message else "The scene could not be rebuilt: " .. tostring(message))
	end)
end

--------------------------------------------------------------------------------------------------------
-- Backups
--------------------------------------------------------------------------------------------------------

-- How many scenes and objects there are in stored data, nil if it cannot be read. The last results are
-- remembered, the windows ask for them every time they are drawn
local described = {}
local describe

local function remember(database, scenes, objects)
	if #described >= 4 then
		table.remove(described, 1)
	end

	table.insert(described, { database = database, scenes = scenes, objects = objects })
	return scenes, objects
end

function describe(database)
	for _, entry in described do
		if entry.database == database then
			return entry.scenes, entry.objects
		end
	end

	local sucess, decoded = pcall(HttpService.JSONDecode, HttpService, database)
	if not sucess or typeof(decoded) ~= "table" then
		return remember(database, nil, nil)
	end

	local scenes, objects = 0, 0
	for _, scene in decoded do
		if typeof(scene) ~= "table" then
			continue
		end

		scenes += 1

		local content = typeof(scene.Objects) == "table" and (scene.Objects.Content or scene.Objects)
		if typeof(content) == "table" then
			objects += count(content)
		end
	end

	return remember(database, scenes, objects)
end

-- Called when the session starts: keeps what was stored at that moment, and moves the previous copy
-- to the daily one when that one is old enough
local function rotateBackups(database)
	if typeof(database) ~= "string" or not describe(database) or (describe(database)) == 0 then
		return
	end

	local recent = ServerStorage:GetAttribute(BACKUP_RECENT)
	if recent == database then
		return
	end

	local now = os.time()
	local recentTime = ServerStorage:GetAttribute(BACKUP_RECENT .. "Time") or 0
	local dailyTime = ServerStorage:GetAttribute(BACKUP_DAILY .. "Time") or 0

	if typeof(recent) == "string" and recent ~= "" and now - dailyTime > DAILY_TIME then
		ServerStorage:SetAttribute(BACKUP_DAILY, recent)
		ServerStorage:SetAttribute(BACKUP_DAILY .. "Time", recentTime)
	end

	ServerStorage:SetAttribute(BACKUP_RECENT, database)
	ServerStorage:SetAttribute(BACKUP_RECENT .. "Time", now)
end

function persistence.getBackups()
	local backups = {}
	for _, key in { BACKUP_RECENT, BACKUP_DAILY } do
		local database = ServerStorage:GetAttribute(key)
		if typeof(database) ~= "string" or database == "" or database == getDatabase() then
			continue
		end

		local scenes, objects = describe(database)
		if not scenes then
			continue
		end

		local time = ServerStorage:GetAttribute(key .. "Time") or 0
		table.insert(backups, {
			Key = key,
			Time = time,
			Scenes = scenes,
			Objects = objects,
			Label = ("%s  (%d scenes, %d objects)"):format(os.date("%Y-%m-%d %H:%M", time), scenes, objects),
		})
	end

	return backups
end

-- Puts a backup in the place of what is stored. What was stored becomes the recent backup, so it can
-- be taken back the same way
function persistence.restoreBackup(key)
	if space.CurrentScene.Id ~= nil then
		notify("Close the scene before restoring a backup.")
		return false
	end

	return transaction(function()
		local backup = ServerStorage:GetAttribute(key)
		if typeof(backup) ~= "string" or not describe(backup) then
			notify("That backup cannot be read.")
			return false
		end

		local current = getDatabase()
		ReplicatedStorage:SetAttribute(DATABASE, backup)

		if typeof(current) == "string" and describe(current) then
			ServerStorage:SetAttribute(BACKUP_RECENT, current)
			ServerStorage:SetAttribute(BACKUP_RECENT .. "Time", os.time())
		end

		load()
		notify("The backup was restored. What was stored before is now the most recent backup.")

		return true
	end)
end

--------------------------------------------------------------------------------------------------------
-- Session
--------------------------------------------------------------------------------------------------------

local function autosave()
	if not persistence.isMine() or space.CurrentScene.Id == nil or state.busy or state.recovering then
		return
	end

	local saved, message = persistence.save()
	if not saved then
		notify("The scene could not be saved: " .. tostring(message))
	elseif message then
		notify("Saved, but " .. message)
	end
end

function persistence.start()
	if state.started then
		return
	end

	state.started = true
	if ReplicatedStorage:GetAttribute(LOCK) == nil then
		ReplicatedStorage:SetAttribute(LOCK, FREE)
	end

	pcall(checkLock)
	pcall(rotateBackups, getDatabase())
	load()
	pcall(removeLeftovers)

	table.insert(state.connections, ReplicatedStorage:GetAttributeChangedSignal(LOCK):Connect(onLockChanged))
	table.insert(state.connections, ReplicatedStorage:GetAttributeChangedSignal(DATABASE):Connect(onDatabaseChanged))
	table.insert(
		state.connections,
		Players.PlayerRemoving:Connect(function()
			task.defer(pcall, checkLock)
		end)
	)

	task.spawn(function()
		local elapsed = 0
		while state.started do
			task.wait(CHECK_TIME)
			if not state.started then
				break
			end

			pcall(checkLock)
			pcall(removeLeftovers)
			elapsed += CHECK_TIME

			if elapsed >= AUTOSAVE_TIME then
				elapsed = 0
				pcall(autosave)
			end
		end
	end)
end

-- The plugin is being unloaded: what is open is stored, the scenes are given back and nothing of this
-- session stays in the place
function persistence.stop()
	if not state.started then
		return
	end

	state.started = false
	for _, connection in state.connections do
		connection:Disconnect()
	end

	table.clear(state.connections)
	if persistence.isMine() then
		if space.CurrentScene.Id ~= nil and not state.recovering then
			pcall(store)
		end

		ReplicatedStorage:SetAttribute(LOCK, FREE)
	end

	pcall(unloadScenes)
end

return persistence
