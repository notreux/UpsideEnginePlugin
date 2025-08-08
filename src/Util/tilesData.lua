local replicatedStorage = game:GetService("ReplicatedStorage")
local packages = script.Parent.Parent.DevPackages
local copyTable = require(packages.UpsideEngine.Private.Util.Internal.CopyTable)
local Encoder = require(packages.UpsideEngine.Private.Util.Internal.Encoder)

local key = "UpsideEnginePluginTiles"
local cache = { loaded = false, content = {} }
local exports = {}

function exports.saveTiles(data)
	local copy = copyTable(data)
	replicatedStorage:SetAttribute(key, Encoder.Encode(copy))
end

function exports.getTiles(): { [string]: tilemapData }
	if cache.loaded then
		return cache.content
	end

	local encodedData = replicatedStorage:GetAttribute(key)
	local decoded = Encoder.Decode(encodedData or "{}")
	cache.content = decoded
	cache.loaded = true

	return cache.content
end

export type tilemapData = {
	name: string,
	imageId: string,
	tilemapScale: number,
	tileSize: number,
	tilesData: {
		[string]: {
			name: string,
			canCollide: boolean,
			zIndex: number,
		},
	},
}

return exports
