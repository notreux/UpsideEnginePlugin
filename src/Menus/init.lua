local icons = require(script.Parent.AppData.Icons)
local menus = {}
local subMenus = {}

local function loadSubMenus()
	for menu, list in subMenus do
		for _, subMenu in list do
			if not menus[subMenu] then
				continue
			end

			menu:AddMenu(menus[subMenu], icons[subMenu])
		end
	end
end

function menus.init(plugin)
	for _, module in ipairs(script:GetChildren()) do
		if not module:IsA("ModuleScript") then
			continue
		end
		local menu = require(module)
		local pluginMenu = plugin:CreatePluginMenu(menu.title, menu.title, icons[menu.title])
		menus[menu.title] = pluginMenu
		menus.load(pluginMenu)
	end

	loadSubMenus()
end

function menus.load(pluginMenu)
	local menu = require(script[pluginMenu.Name])
	for _, action in ipairs(menu.actions) do
		if action:match("separator/") then
			pluginMenu:AddSeparator()
			continue
		elseif action:match("menu/") then
			subMenus[pluginMenu] = subMenus[pluginMenu] or {}
			table.insert(subMenus[pluginMenu], action:split("/")[2])
			continue
		end

		pluginMenu:AddNewAction(tostring(math.random()), action, icons[action])
	end

	loadSubMenus()
end

return menus
