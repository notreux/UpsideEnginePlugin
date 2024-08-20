local replicatedStorage = game:GetService("ReplicatedStorage")
local packages = script.Parent.Parent.DevPackages
local copyTable = require(packages.UpsideEngine.Private.Util.Internal.CopyTable)
local Encoder = require(packages.UpsideEngine.Private.Util.Internal.Encoder)

local key = "UpsideEnginePluginTiles"
local exports = {}

function exports.saveTiles(data)
	local copy = copyTable(data)
	replicatedStorage:SetAttribute(key, Encoder.Encode(copy))
end

function exports.getTiles()
	local encodedData = replicatedStorage:GetAttribute(key)
	local decoded = Encoder.Decode(encodedData or "{}")
	return decoded
end

return exports
