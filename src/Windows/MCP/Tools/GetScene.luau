local Main = script.Parent.Parent
local editor = require(Main.Lib.Editor)
local overview = require(Main.Lib.Overview)
local Types = require(Main.Types)

return {
	name = "GetScene",
	changes = false,
	run = function()
		return overview(editor.getScene())
	end,
} :: Types.Tool
