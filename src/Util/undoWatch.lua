-- Undo and redo of Studio roll back everything that changed in the place, and the attributes where this
-- plugin keeps its data (the scenes, who is editing them, the tilemaps) are part of that. None of it is
-- meant to be undone that way, so whoever keeps data in an attribute asks here whether a change it did
-- not make can be an undo, and puts its data back if it is
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local Players = game:GetService("Players")

-- Studio tells that it undid something right after the place changes, never long after
local UNDO_TIME = 1

-- Whoever keeps the keys pressed undoes one step after another. Until that stops for this long the
-- place is left alone: Studio was seen to close by itself, now and then, when the data of the scenes
-- was written while it was going through its history
local QUIET_TIME = 0.5

local last = -math.huge
local watches = {}
local undoWatch = {}

for _, name in { "OnUndo", "OnRedo" } do
	pcall(function()
		ChangeHistoryService[name]:Connect(function()
			last = os.clock()

			for _, onUndone in watches do
				onUndone()
			end
		end)
	end)
end

-- Whether Studio just undid or redid something
function undoWatch.wasUndone()
	return os.clock() - last < UNDO_TIME
end

-- Whether Studio is still going through its history: one step was just made, another one may follow
function undoWatch.isUndoing()
	return os.clock() - last < QUIET_TIME
end

-- Follows a piece of data that an undo can bring back. Its owner notes what the data became every time
-- it changes without the owner doing it, and asks later whether an undo can be what changed it: Studio
-- just undid something, or it did when the data became that. The second is what still holds when the
-- question comes late, because Studio hung for a moment or because the undos took a while to stop
function undoWatch.watch()
	local noted = nil
	local watch = {}

	function watch.note(value)
		noted = { value = value, at = os.clock(), undone = undoWatch.wasUndone() }
	end

	function watch.clear()
		noted = nil
	end

	function watch.isUndone(value)
		return undoWatch.wasUndone() or (noted ~= nil and noted.undone and noted.value == value)
	end

	-- Studio tells a moment after the place changes. Nothing of the place is read then: Studio may
	-- already be at its next step
	table.insert(watches, function()
		if noted and os.clock() - noted.at < UNDO_TIME then
			noted.undone = true
		end
	end)

	return watch
end

-- Whether somebody else is in the place. When nobody is, what changes in it without this session doing
-- it, right when Studio undid something, can only be what the undo brought back
function undoWatch.isShared()
	return #Players:GetPlayers() > 1
end

-- A short text that stands for a long one. An undo can bring back anything that was stored since Studio
-- was opened, so everything that was stored has to be remembered: these are, and not the data itself
local lastText, lastFingerprint = nil, nil

function undoWatch.fingerprint(text)
	if text == lastText then
		return lastFingerprint
	end

	local length = #text
	local a, b = 0, 0

	for index = 1, length - length % 4, 4 do
		local b1, b2, b3, b4 = string.byte(text, index, index + 3)
		local word = b1 + b2 * 256 + b3 * 65536 + b4 * 16777216
		a = (a * 33 + word) % 4294967291
		b = (b * 65599 + word) % 4294967279
	end

	for index = length - length % 4 + 1, length do
		local byte = string.byte(text, index)
		a = (a * 33 + byte) % 4294967291
		b = (b * 65599 + byte) % 4294967279
	end

	lastText, lastFingerprint = text, ("%d:%d:%d"):format(length, a, b)
	return lastFingerprint
end

return undoWatch
