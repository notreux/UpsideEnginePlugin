local onDown = Instance.new("BindableEvent")
local onUp = Instance.new("BindableEvent")
local state = {
	mouseButton1Down = false,
	mouseButton2Down = false,
	onButtonDown = onDown.Event,
	onButtonUp = onUp.Event,
}

function state.listenChanges(_, input)
	if
		not (
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.MouseButton2
		)
	then
		return
	end

	local name = input.UserInputType.Name
	local mouseAction = "m" .. name:sub(2, #name) .. "Down"

	local active = input.UserInputState == Enum.UserInputState.Begin
	local event = if active then onDown else onUp

	event:Fire(input.UserInputType.Name)
	state[mouseAction] = active
end

return state
