local store = {}
store.__index = store

function store.new()
	return setmetatable({
		__events = {},
		data = {},
		id = math.random(),
	}, store)
end

function store:get(key)
	return self.data[key]
end

function store:set(key, value)
	local event = self.__events[key]
	self.data[key] = value

	if event then
		event:Fire(value)
	end
end

function store:setData(data)
	for key, value in pairs(data) do
		self:set(key, value)
	end
end

function store:onChange(property)
	local events = self.__events
	if not events[property] then
		events[property] = Instance.new("BindableEvent")
	end

	return events[property].Event
end

return store
