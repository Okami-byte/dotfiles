-- Daily note, top right (skhd: alt - n)
local wezterm = require("wezterm")
local appearance = require("appearance")
local config = wezterm.config_builder()

appearance.popup(config, "FLOATING_NOTES", function(screen, dims)
	return screen.x + screen.width - dims.pixel_width - 30, screen.y + 110
end)
config.default_cwd = wezterm.home_dir .. "/Notes/04 - Daily"
config.default_prog = { "/opt/homebrew/bin/nvim", "-c", "Obsidian today" }
config.initial_cols = 60
config.initial_rows = 38
config.window_padding = { left = 0, right = 0, top = 10, bottom = 0 }

return config
