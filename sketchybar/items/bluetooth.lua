-- Bluetooth: blue 󰂯 when on, red 󰂲 when off. Reads and sets state with blueutil.
-- Left click: popup with a power row and the paired devices (connected ones in
-- blue); clicking a device connects or disconnects it.
-- Right click: the native Bluetooth menu (Control Center when it's hidden).
local popup = require("helpers/popup")

local mod = {}

local popup_width = 220
local MAX_DEVICES = 8 -- popup rows are created once and reused
local EVENT = "bluetooth_change"

-- Setup
function mod.setup(icons, palette)
	mod.properties = {
		position = "right",
		update_freq = 10, -- blueutil has no change notifications

		icon = {
			string = icons.bluetooth.on,
			font = { family = icons.nerd_font, style = "Regular", size = 16.0 },
			color = palette.colors.blue,
			padding_right = 0,
		},
		label = { drawing = false },

		popup = { align = "center" },
	}

	return mod
end

local function set_power_state(on, icons, palette)
	mod.state.on = on
	mod.item:set({
		icon = {
			string = on and icons.bluetooth.on or icons.bluetooth.off,
			color = on and palette.colors.blue or palette.colors.red,
		},
	})
	mod.power:set({
		icon = { string = on and icons.bluetooth.on or icons.bluetooth.off },
		label = { string = on and "On" or "Off", color = on and palette.colors.blue or palette.colors.red },
	})
end

local function update(icons, palette)
	return function()
		sbar.exec(execs.blueutil .. " -p", function(result)
			set_power_state(result:match("1") ~= nil, icons, palette)
		end)
	end
end

-- Fills the device rows from `blueutil --paired`, connected devices first
local function fetch_devices(palette)
	return function()
		if not mod.state.on then
			for _, row in ipairs(mod.rows) do
				row:set({ drawing = false })
			end
			return
		end

		sbar.exec(execs.blueutil .. " --paired", function(result)
			local devices = {}
			for line in result:gmatch("[^\n]+") do
				local address = line:match("address: ([%x%-]+)")
				local name = line:match('name: "(.-)"')
				if address then
					table.insert(devices, {
						address = address,
						name = name or address,
						connected = line:find("not connected", 1, true) == nil,
					})
				end
			end
			table.sort(devices, function(a, b)
				if a.connected ~= b.connected then
					return a.connected
				end
				return a.name < b.name
			end)

			for i, row in ipairs(mod.rows) do
				local device = devices[i]
				row.device = device
				if device then
					row:set({
						drawing = true,
						label = {
							string = device.name,
							color = device.connected and palette.colors.blue or palette.text.subtle,
						},
					})
				else
					row:set({ drawing = false })
				end
			end
		end)
	end
end

local function add_popup_items(item, icons, palette)
	mod.power = sbar.add("item", {
		position = "popup." .. item.name,
		width = popup_width,
		icon = {
			align = "left",
			string = icons.bluetooth.on,
			font = { family = icons.nerd_font, style = "Regular", size = 15.0 },
		},
		label = { align = "right", string = "…", font = { style = "Bold" } },
		background = { color = 0x00000000 },
	})

	mod.rows = {}
	for i = 1, MAX_DEVICES do
		local row = sbar.add("item", {
			position = "popup." .. item.name,
			drawing = false,
			width = popup_width,
			icon = { drawing = false },
			label = { align = "left", string = "", max_chars = 28 },
			background = { color = 0x00000000 },
		})
		mod.rows[i] = row
	end
end

-- Load
function mod.load(icons, palette)
	mod.state = { on = true }

	mod.item = sbar.add("item", "bluetooth", mod.properties)
	popup.register(mod.item)

	mod.item:set({
		popup = {
			background = {
				color = palette.popup.background,
				corner_radius = 10,
				border_width = 1,
				border_color = palette.zone.border,
			},
		},
	})

	add_popup_items(mod.item, icons, palette)

	local refresh = update(icons, palette)
	local refresh_devices = fetch_devices(palette)

	sbar.add("event", EVENT)
	mod.item:subscribe({ "routine", "forced", "system_woke", EVENT }, refresh)

	mod.item:subscribe("mouse.clicked", function(env)
		if env.BUTTON == "right" then
			popup.hide(mod.item)
			clickMenuExtra(menu_items.bluetooth.ids)
		else
			popup.toggle(mod.item, refresh_devices)
		end
	end)
	popup.auto_hide(mod.item)

	mod.power:subscribe("mouse.clicked", function()
		local on = not mod.state.on
		sbar.exec(execs.blueutil .. " -p " .. (on and "1" or "0"), function()
			set_power_state(on, icons, palette)
			refresh_devices()
		end)
	end)

	for _, row in ipairs(mod.rows) do
		row:subscribe("mouse.clicked", function()
			local device = row.device
			if not device then
				return
			end
			row:set({ label = { color = palette.colors.yellow } }) -- in progress
			local action = device.connected and " --disconnect " or " --connect "
			sbar.exec(execs.blueutil .. action .. device.address, refresh_devices)
		end)
	end

	refresh()
	return mod
end

return mod
