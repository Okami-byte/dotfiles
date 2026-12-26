-- Quick terminal (skhd: alt - t)
local wezterm = require("wezterm")
local appearance = require("appearance")
local fonts = require("fonts")
local window = require("window")
local config = wezterm.config_builder()

appearance.apply(config)
config.font_size = fonts.popup_size
window.popup(config, "floaterm")

return config
