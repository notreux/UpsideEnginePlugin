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
	local f = wrap(require(scr))
	f(plugin)
end
