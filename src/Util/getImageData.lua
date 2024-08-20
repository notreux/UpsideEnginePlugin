local assetService = game:GetService("AssetService")
local cache = {}

return function(id)
	local sucess, imageData = nil, nil
	for retries = 1, 10 do
		sucess, imageData = pcall(assetService.CreateEditableImageAsync, assetService, id)

		if sucess then
			cache[id] = imageData
			return imageData
		end
	end

	return Instance.new("EditableImage")
end
