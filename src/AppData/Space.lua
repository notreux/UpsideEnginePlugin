local HttpService = game:GetService("HttpService")

-- Identifies this session of the plugin among the people that edit the place: "<user id>-<session>".
-- The user id tells whether whoever holds the scenes is still around
local function getEditorId()
	local sucess, userId = pcall(function()
		return game:GetService("StudioService"):GetUserId()
	end)

	local session = HttpService:GenerateGUID(false):gsub("-", ""):sub(1, 12)
	return ("%d-%s"):format(if sucess and typeof(userId) == "number" then userId else 0, session)
end

return {
	CurrentScene = {} :: Scene,
	Scenes = {} :: Dictionary<string, Scene>,
	Message = nil,
	EditorId = getEditorId(),
}
