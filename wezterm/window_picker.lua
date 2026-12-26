-- Window for the yabai window picker (skhd: alt - f).
-- Opened by kitty/scripts/window_picker.sh, which also holds the picker itself.
local wezterm = require("wezterm")
local appearance = require("appearance")
local config = wezterm.config_builder()

appearance.popup(config, "window-picker", appearance.center)
config.initial_cols = 90
config.initial_rows = 16
config.window_padding = { left = 10, right = 10, top = 10, bottom = 10 }

return config
