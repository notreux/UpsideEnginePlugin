local icons = require(script.Parent.Parent.AppData.Icons)
local plugin = plugin or getfenv().PluginManager():CreatePlugin() :: Plugin
local actions = {}
local SpecialSection = {}
SpecialSection.__index = SpecialSection

function SpecialSection.new(class)
	return setmetatable({ name = class, icon = icons[class], actions = {} }, SpecialSection)
end

function SpecialSection:load(menu: PluginMenu)
	for _, option in self.options do
		local action = actions[option]
		if not action then
			action = plugin:CreatePluginAction(option, option, option, self.icon)
			actions[option] = action
		end

		menu:AddAction(action)
	end
end

function SpecialSection:has(option)
	return table.find(self.options, option) ~= nil
end

function SpecialSection:execute(object, action)
	action = action:split(" ")
	action = action[1] .. action[2]

	return self.actions[action](object)
end

return SpecialSection
