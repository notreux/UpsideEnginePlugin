local runService = game:GetService("RunService")
if runService:IsRunning() then
	return
end

local wrap = coroutine.wrap
local runtime = script.Parent.Runtime
local scripts = {
	runtime.Setup,
	runtime.Toolbar,
	runtime.Actions,
}

for _, scr in ipairs(scripts) do
	local source = require(scr)
	if typeof(source) ~= "function" then
		return
	end
	
	local f = wrap(source)
	f(plugin)
end
