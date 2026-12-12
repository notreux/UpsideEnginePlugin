local replicatedStorage = game:GetService("ReplicatedStorage")
local packages = script.Parent.Parent.DevPackages
local copyTable = require(packages.upsideengine.Lib.Util.Internal.CopyTable)
local Encoder = require(packages.upsideengine.Lib.Util.Internal.Encoder)
local undoWatch = require(script.Parent.undoWatch)

local key = "UpsideEnginePluginTiles"
local SETTLE_TIME = 0.25

local cache = { loaded = false, content = {}, stored = nil }

-- Everything the attribute held in this session, by its fingerprint: an undo can bring any of it back,
-- however long ago it was written
local seen = {}

-- What the attribute holds since it last changed without this session doing it, and whether an undo did
local rollback = undoWatch.watch()
local changed = Instance.new("BindableEvent")
local exports = {}

-- Fires when the tilemaps were changed by another person of a shared session
exports.changed = changed.Event

local function decode(encodedData)
	if typeof(encodedData) ~= "string" or encodedData == "" then
		return {}
	end

	local sucess, decoded = pcall(Encoder.Decode, encodedData)
	return if sucess and typeof(decoded) == "table" then decoded else nil
end

local function encode(data)
	local sucess, encoded = pcall(function()
		return Encoder.Encode(copyTable(data))
	end)

	return if sucess then encoded else nil
end

local function remember(encodedData)
	if typeof(encodedData) ~= "string" then
		return
	end

	seen[undoWatch.fingerprint(encodedData)] = true
end

function exports.saveTiles(data)
	-- The windows save every time they are drawn, the attribute is only written when something changed
	local encoded = encode(data)
	if not encoded or encoded == cache.stored then
		return
	end

	cache.stored = encoded
	remember(encoded)
	replicatedStorage:SetAttribute(key, encoded)
end

function exports.getTiles(): { [string]: tilemapData }
	if cache.loaded then
		return cache.content
	end

	-- What is remembered as stored is how this session writes that same data: two sessions can write
	-- it in a different order, and comparing with the text of the other one would make them answer
	-- each other forever
	local encodedData = replicatedStorage:GetAttribute(key)
	cache.content = decode(encodedData) or {}
	cache.stored = encode(cache.content)
	cache.loaded = true
	remember(encodedData)

	return cache.content
end

-- The windows keep the table that getTiles gave them, so what another person stored is put into that
-- same table. Without this, the next save of this session would erase the tilemaps the other one added
local function onChanged()
	if undoWatch.isUndoing() then
		-- Studio is going through its history: the tilemaps are looked at when it is done
		task.delay(SETTLE_TIME, onChanged)
		return
	end

	local encodedData = replicatedStorage:GetAttribute(key)
	if not cache.loaded or encodedData == cache.stored then
		return
	end

	-- Undo and redo of Studio roll this attribute back like anything else in the place, down to having
	-- no tilemaps at all. The tilemaps are not undone that way: what this session has is put back
	-- What nobody else can have stored is from before this session, when there is nobody else
	local isOlder = typeof(encodedData) ~= "string"
		or encodedData == ""
		or seen[undoWatch.fingerprint(encodedData)] ~= nil
		or not undoWatch.isShared()

	if isOlder and rollback.isUndone(encodedData) then
		rollback.clear()
		if cache.stored then
			replicatedStorage:SetAttribute(key, cache.stored)
		end

		return
	end

	local decoded = decode(encodedData)
	if not decoded or encode(decoded) == cache.stored then
		return
	end

	rollback.clear()
	remember(encodedData)
	table.clear(cache.content)
	for index, value in decoded do
		cache.content[index] = value
	end

	cache.stored = encode(cache.content)
	changed:Fire()
end

replicatedStorage:GetAttributeChangedSignal(key):Connect(function()
	local encodedData = replicatedStorage:GetAttribute(key)
	if cache.loaded and encodedData ~= cache.stored then
		rollback.note(encodedData)
	end

	-- Studio tells that it undid something a moment after the attribute changes
	task.delay(SETTLE_TIME, onChanged)
end)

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
