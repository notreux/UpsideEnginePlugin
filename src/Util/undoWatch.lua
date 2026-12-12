-- Undo and redo of Studio roll back everything that changed in the place, and the attributes where this
-- plugin keeps its data (the scenes, who is editing them, the tilemaps) are part of that. None of it is
-- meant to be undone that way, so whoever keeps data in an attribute asks here whether a change it did
-- not make can be an undo, and puts its data back if it is
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Studio tells that it undid something right after the place changes, never long after
local UNDO_TIME = 1

local last = -math.huge
local undoWatch = {}

for _, name in { "OnUndo", "OnRedo" } do
	pcall(function()
		ChangeHistoryService[name]:Connect(function()
			last = os.clock()
		end)
	end)
end

-- Whether Studio just undid or redid something
function undoWatch.wasUndone()
	return os.clock() - last < UNDO_TIME
end

return undoWatch
