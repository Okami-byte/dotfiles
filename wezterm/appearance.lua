-- Look shared by every WezTerm window: the main terminal (wezterm.lua) and the
-- popups (floating_terminal, floating_notes, window_picker). Change it here.
-- Fonts live in fonts.lua, window settings in window.lua.
local wezterm = require("wezterm")
local fonts = require("fonts")

local M = {}

-- Follows macOS light/dark mode
local themes = {
	light = {
		color_scheme = "Rosé Pine Dawn (Gogh)",
		colors = { cursor_bg = "#b4637a", cursor_border = "#b4637a", cursor_fg = "#faf4ed" },
		macos_window_background_blur = 99,
		window_background_opacity = 0.70, -- looks the same as Rex at 70% transparency
	},
	dark = {
		color_scheme = "Rosé Pine (Gogh)",
		colors = {
			-- background = "#0a0505",
			background = "#1c1d24",
			cursor_bg = "#eb6f92",
			cursor_border = "#eb6f92",
			cursor_fg = "#191724",
		},
		macos_window_background_blur = 85,
		window_background_opacity = 0.60,
	},
}

local function theme_for(appearance)
	return appearance:find("Dark") and themes.dark or themes.light
end

-- Keep open windows in sync when macOS switches light/dark or this file is saved
wezterm.on("window-config-reloaded", function(window)
	local overrides = window:get_config_overrides() or {}
	local theme = theme_for(window:get_appearance())
	local changed = false
	for _, key in ipairs({ "background", "cursor_bg", "cursor_border", "cursor_fg" }) do
		if (overrides.colors or {})[key] ~= theme.colors[key] then
			changed = true
		end
	end
	for key, value in pairs(theme) do
		if key ~= "colors" and overrides[key] ~= value then
			changed = true
		end
		overrides[key] = value
	end
	if changed then
		window:set_config_overrides(overrides)
	end
end)

function M.apply(config)
	-- Same cursor as kitty. fish and nvim set their own shape, which wins there
	config.default_cursor_style = "BlinkingUnderline"
	config.cursor_blink_rate = 500
	config.cursor_blink_ease_in = "Constant"
	config.cursor_blink_ease_out = "Constant"

	for key, value in pairs(theme_for(wezterm.gui.get_appearance())) do
		config[key] = value
	end

	fonts.apply(config)
end

return M
