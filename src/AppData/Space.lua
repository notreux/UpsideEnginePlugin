return {
	CurrentScene = {} :: Scene,
	Scenes = {} :: Dictionary<string, Scene>,
	Message = nil,
	EditorId = tostring(math.random()):split(".")[2],
	LastEditorId = 0,
}
