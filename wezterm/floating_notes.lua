-- Daily note, top right (skhd: alt - n)
local wezterm = require("wezterm")
local appearance = require("appearance")
local fonts = require("fonts")
local window = require("window")
local config = wezterm.config_builder()

appearance.apply(config)
config.font_size = fonts.popup_size
window.popup(config, "FLOATING_NOTES")
config.default_cwd = wezterm.home_dir .. "/Notes/04 - Daily"
config.default_prog = { "/opt/homebrew/bin/nvim", "-c", "Obsidian today" }

return config
