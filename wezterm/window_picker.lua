-- Window for the yabai window picker (skhd: alt - f).
-- Opened by kitty/scripts/window_picker.sh, which also holds the picker itself.
local wezterm = require("wezterm")
local appearance = require("appearance")
local fonts = require("fonts")
local window = require("window")
local config = wezterm.config_builder()

appearance.apply(config)
config.font_size = fonts.popup_size
window.popup(config, "window-picker")

return config
