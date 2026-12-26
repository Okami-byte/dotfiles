-- Window for the yabai window picker (skhd: shift + alt - f).
-- Opened by kitty/scripts/window_picker.sh, which also holds the picker itself.
local wezterm = require("wezterm")
local config = wezterm.config_builder()

wezterm.on("gui-startup", function(cmd)
	local _, pane, window = wezterm.mux.spawn_window(cmd or {})
	local gui = window:gui_window()
	gui:perform_action(wezterm.action.ToggleAlwaysOnTop, pane)
	local screen = wezterm.gui.screens().active
	local dims = gui:get_dimensions()
	gui:set_position(
		screen.x + math.floor((screen.width - dims.pixel_width) / 2),
		screen.y + math.floor((screen.height - dims.pixel_height) / 2)
	)
end)

-- Borderless, so yabai doesn't treat it as a normal window and tile it
config.window_decorations = "NONE"
config.initial_cols = 90
config.initial_rows = 16
config.window_padding = { left = 10, right = 10, top = 10, bottom = 10 }
config.enable_tab_bar = false
config.exit_behavior = "Close"
config.window_close_confirmation = "NeverPrompt"

config.font = wezterm.font_with_fallback({ "JetBrains Mono", "Symbols Nerd Font Mono" })
config.font_size = 13
config.color_scheme = "Rosé Pine (Gogh)"
config.window_background_opacity = 0.60
config.macos_window_background_blur = 95

return config
