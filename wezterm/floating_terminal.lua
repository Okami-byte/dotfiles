-- Quick terminal (skhd: alt - t)
local wezterm = require("wezterm")
local appearance = require("appearance")
local config = wezterm.config_builder()

appearance.popup(config, "floaterm", appearance.center)
config.initial_cols = 110
config.initial_rows = 32
config.window_padding = { left = 8, right = 8, top = 10, bottom = 8 }

return config
