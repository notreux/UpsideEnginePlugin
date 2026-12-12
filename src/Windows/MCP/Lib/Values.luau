-- What a property holds, as it is written in JSON and read back from it
local values = {}

-- The numbers inside these types are stored with less precision than the ones of Luau: 0.1 comes back
-- as 0.10000000149
local function round(number: number): number
	return math.round(number * 10000) / 10000
end

local function isNumber(value: any): boolean
	return typeof(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local function isList(value: any, length: number): boolean
	if typeof(value) ~= "table" or #value ~= length then
		return false
	end

	for index = 1, length do
		if not isNumber(value[index]) then
			return false
		end
	end

	return true
end

-- Nil when it is something that cannot be written
function values.toJson(value: any): any
	local kind = typeof(value)
	if kind == "boolean" or kind == "string" then
		return value
	elseif kind == "number" then
		return if isNumber(value) then value else nil
	elseif kind == "Vector2" then
		return { round(value.X), round(value.Y) }
	elseif kind == "Color3" then
		return "#" .. value:ToHex()
	elseif kind == "UDim2" then
		return { round(value.X.Scale), value.X.Offset, round(value.Y.Scale), value.Y.Offset }
	elseif kind == "UDim" then
		return { round(value.Scale), value.Offset }
	elseif kind == "EnumItem" then
		return value.Name
	end

	return nil
end

-- The value that was written, of the type of what the property holds now. False and why when what was
-- written cannot be a value of that type
function values.fromJson(written: any, current: any): (boolean, any)
	local kind = typeof(current)
	if kind == "boolean" or kind == "string" then
		if typeof(written) ~= kind then
			return false, "it takes a " .. kind
		end

		return true, written
	elseif kind == "number" then
		if not isNumber(written) then
			return false, "it takes a number"
		end

		return true, written
	elseif kind == "Vector2" then
		if not isList(written, 2) then
			return false, "it takes two numbers: [x, y]"
		end

		return true, Vector2.new(written[1], written[2])
	elseif kind == "Color3" then
		local isHex = typeof(written) == "string" and written:match("^#?%x%x%x%x%x%x$") ~= nil
		if not isHex then
			return false, 'it takes a color written as "#rrggbb"'
		end

		return true, Color3.fromHex(written)
	elseif kind == "UDim2" then
		if not isList(written, 4) then
			return false, "it takes four numbers: [x scale, x offset, y scale, y offset]"
		end

		return true, UDim2.new(written[1], written[2], written[3], written[4])
	elseif kind == "UDim" then
		if not isList(written, 2) then
			return false, "it takes two numbers: [scale, offset]"
		end

		return true, UDim.new(written[1], written[2])
	elseif kind == "EnumItem" then
		local names = {}
		for _, item in current.EnumType:GetEnumItems() do
			if item.Name == written then
				return true, item
			end

			table.insert(names, item.Name)
		end

		return false, "it takes one of: " .. table.concat(names, ", ")
	end

	return false, "it cannot be changed from here"
end

return values
