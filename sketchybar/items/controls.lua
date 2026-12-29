local mod = {}

-- Setup
function mod.setup(icons, palette)
	mod.properties = {
		alias = {
			position = "right",
			padding_left = 3,
			padding_right = 4,

			icon = { drawing = false },
			label = { drawing = false },
		},
		control_center = {
			position = "right",

			icon = {
				string = icons.control_center,
				color = palette.text.primary,
			},

			label = {
				drawing = false,
			},
		},
	}

	mod.items = {}
	return mod
end

-- Load
function mod.load()
	local item = sbar.add("item", mod.properties.control_center)
	item:subscribe("mouse.clicked", function(env)
		clickMenuExtra(menu_items.control_center.ids)
	end)

	mod.control_center = item
	return mod
end

-- menu_item: an entry of menu_items (init.lua)
function mod.alias(menu_item)
	local item = sbar.add("alias", menu_item.alias, mod.properties.alias)
	item:subscribe("mouse.clicked", function(env)
		clickMenuExtra(menu_item.ids)
	end)

	mod.items[menu_item] = item
	return mod
end

return mod
