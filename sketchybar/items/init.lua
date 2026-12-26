local mod = {}

-- Items that can fill the slot next to the user item (config.slot)
local SLOT_ITEMS = { focus = true, caffeinate = true, servers = true, agents = true }

-- Setup
function mod.setup(bar, zones, icons, palette)
	mod.config = {
		margin = 5,
		padding = {
			outer = 2,
			inner = 5,
		},
	}

	mod.defaults = {
		updates = "when_shown",
		update_freq = 120,
		padding_right = mod.config.margin,
		padding_left = mod.config.margin,

		icon = {
			color = palette.colors.blue,
			font = { family = config.font, style = "Regular", size = 14.0 },
			padding_left = mod.config.padding.outer,
			padding_right = mod.config.padding.inner,
		},

		alias = {
			color = palette.colors.cyan,
		},

		label = {
			color = palette.text.primary,
			font = { family = config.font, style = "Semibold", size = 10.0 },
			padding_left = 0,
			padding_right = mod.config.padding.outer + 1,
		},

		background = {
			corner_radius = zones.properties.background.corner_radius,
			--color = 0xFFFF0000
		},
	}

	sbar.default(mod.defaults)

	-- Left
	mod.logo = require("items.logo").setup(bar, zones, mod, icons, palette)
	mod.menus = require("items.menus").setup(icons, palette)
	mod.spaces = require("items.spaces").setup(bar, zones, palette)

	-- Right
	mod.controls = require("items.controls").setup(icons, palette)

	mod.date = require("items.date").setup(palette)

	mod.mic = require("items.mic").setup(mod, icons, palette)
	mod.video = require("items.video").setup(mod, icons, palette)
	mod.sound = require("items.sound").setup(mod, icons, palette)

	mod.battery = require("items.battery").setup(icons, palette)
	mod.wifi = require("items.wifi").setup(icons, palette)
	mod.display = require("items.display").setup(mod, icons)

	mod.pkgs = require("items.pkgs").setup(icons, palette)
	mod.user = require("items.user").setup(icons, palette)
	-- One slot, one item: config.slot picks which (only that one ever runs)
	mod.slot = require("items." .. (SLOT_ITEMS[config.slot] and config.slot or "focus")).setup(icons, palette)
	if config.slot ~= "agents" then
		require("items.agents").stopWatcher()
	end

	mod.separator = require("items.separator").setup(zones, icons, palette)
	mod.player = require("items.player").setup(bar, icons, palette)
	mod.cpu = require("items.cpu").setup(bar, palette)

	return mod
end

-- Load
function mod.load(zones, icons, palette)
	--   Module   |        Load Method             |      Adjustements
	mod.logo.load(mod.menus, mod.spaces)
	mod.menus.load(zones)
	mod.spaces.load(zones)

	mod.date.load()

	mod.controls.load() --.control_center:set({ alias = { color = palette.colors.orange }})

	mod.mic.load(icons, palette).item:set({ padding_left = mod.config.margin - 4 })
	mod.video.load()
	mod.sound.load(mod, icons, palette).item:set({ padding_right = 4 })

	mod.battery.load(icons, palette).item:set({ padding_left = 0 })
	mod.wifi.load(mod, icons, palette).item:set({ padding_left = 0 })
	mod.display.load()

	mod.pkgs.load(icons, palette).item:set({ padding_left = 0 })
	mod.user.load()
	mod.slot.load(icons, palette)

	if mod.slot.item then
		mod.user.item:set({ padding_left = 0 })
	end

	if config.controls ~= nil and next(config.controls) ~= nil then
		if mod.slot.item then
			mod.slot.item:set({ padding_left = 0 })
		else
			mod.user.item:set({ padding_left = 0 })
		end

		local last_item

		for _, control in pairs(config.controls) do
			last_item = mod.controls.alias(control).items[control]
			last_item:set({ padding_left = mod.controls.properties.alias.padding_left - mod.config.margin })
		end

		last_item:set({ padding_left = mod.controls.properties.alias.padding_left })
	end

	mod.separator.load()
	mod.player.load(mod.separator, icons)
	mod.cpu.load(mod.separator, palette)

	-- Zone setup
	zones.brackets.dynamic_brackets[1] = {
		mod.controls.control_center,
	}

	zones.brackets.dynamic_brackets[2] = {
		mod.mic.item,
		mod.video.item,
		mod.sound.slider,
		mod.sound.item,
	}

	zones.brackets.dynamic_brackets[3] = {
		mod.battery.item,
		mod.wifi.item,
		mod.display.item,
	}

	zones.brackets.dynamic_brackets[4] = {
		mod.pkgs.item,
		mod.user.item,
		mod.slot.item,
		["bracket"] = { show = false },
		["on_right_click"] = function(separator, _)
			mod.cpu.toggle(separator, icons)
		end,
	}

	for _, item in pairs(mod.controls.items) do
		table.insert(zones.brackets.dynamic_brackets[4], item)
	end
end

return mod
