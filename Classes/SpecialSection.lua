local icons = require(script.Parent.Parent.AppData.Icons)
local SpecialSection = {}
SpecialSection.__index = SpecialSection

function SpecialSection.new(class)
	return setmetatable({ name = class, icon = icons[class], actions = {} }, SpecialSection)
end

function SpecialSection:load(menu)
	for _, option in self.options do
		menu:AddNewAction(tostring(math.random()), option, self.icon)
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
