-- Look shared by every WezTerm window: the main terminal (wezterm.lua) and the
-- popups (floating_terminal, floating_notes, window_picker). Change it here.
local wezterm = require("wezterm")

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
			background = "#0a0505",
			cursor_bg = "#eb6f92",
			cursor_border = "#eb6f92",
			cursor_fg = "#191724",
		},
		macos_window_background_blur = 95,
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
	-- Same font as kitty. SF Pro is last: it has the Apple SF Symbols used in
	-- starship.toml, which wezterm (unlike kitty) does not find on its own
	config.font = wezterm.font_with_fallback({
		"JetBrains Mono",
		"Symbols Nerd Font Mono",
		"Noto Color Emoji",
		"Menlo",
		"SF Pro",
	})
end

-- Shared setup for popups. `place(screen, dims)` returns the window's x, y in pixels.
function M.popup(config, title, place)
	M.apply(config)
	config.font_size = 13
	config.window_decorations = "NONE" -- borderless, so yabai doesn't tile it
	config.enable_tab_bar = false
	config.exit_behavior = "Close"
	config.window_close_confirmation = "NeverPrompt"
	-- Popups start outside a login shell, so add Homebrew for nvim's tools
	config.set_environment_variables = { PATH = "/opt/homebrew/bin:" .. (os.getenv("PATH") or "/usr/bin:/bin") }

	-- toggle_popup.sh finds the window by this title
	wezterm.on("format-window-title", function()
		return title
	end)

	wezterm.on("gui-startup", function(cmd)
		local _, pane, window = wezterm.mux.spawn_window(cmd or {})
		local gui = window:gui_window()
		gui:perform_action(wezterm.action.ToggleAlwaysOnTop, pane)
		local screen = wezterm.gui.screens().active
		gui:set_position(place(screen, gui:get_dimensions()))
	end)
end

function M.center(screen, dims)
	return screen.x + math.floor((screen.width - dims.pixel_width) / 2),
		screen.y + math.floor((screen.height - dims.pixel_height) / 2)
end

return M
