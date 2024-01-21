local replicatedStorage = game:GetService("ReplicatedStorage")
local menus = require(script.Parent.Parent.Menus)

return function(plugin)
	menus.init(plugin)
	if replicatedStorage:FindFirstChild("UpsideEngineSocket") then
		return
	end

	local socket = Instance.new("RemoteEvent")
	socket.Name = "UpsideEngineSocket"
	socket.Parent = replicatedStorage
end
