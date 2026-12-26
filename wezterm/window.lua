-- Window settings: size, padding, borders, tab bar, fullscreen, popup placement.
-- Blur and opacity change with light/dark mode, so they live in appearance.lua.
local wezterm = require("wezterm")

local M = {}

-- Main terminal
function M.apply(config)
	-- Removes the macos bar at the top with the 3 buttons
	config.window_decorations = "RESIZE"
	config.enable_tab_bar = false
	config.window_close_confirmation = "NeverPrompt"
	-- Zooming text keeps the window size, so yabai's tiling stays put
	config.adjust_window_size_when_changing_font_size = false
	-- Fullscreen (ctrl + f) covers the whole display, including beside the notch
	config.macos_fullscreen_extend_behind_notch = true
end

-- Where a popup opens. Each returns the window's x, y in pixels.
local function center(screen, dims)
	return screen.x + math.floor((screen.width - dims.pixel_width) / 2),
		screen.y + math.floor((screen.height - dims.pixel_height) / 2)
end

local function top_right(screen, dims)
	return screen.x + screen.width - dims.pixel_width - 30, screen.y + 110
end

-- Keyed by window title, which toggle_popup.sh uses to find the window
local popups = {
	["floaterm"] = {
		cols = 110,
		rows = 32,
		padding = { left = 8, right = 8, top = 10, bottom = 8 },
		place = center,
	},
	["FLOATING_NOTES"] = {
		cols = 60,
		rows = 38,
		padding = { left = 0, right = 0, top = 10, bottom = 0 },
		place = top_right,
	},
	["window-picker"] = {
		cols = 90,
		rows = 16,
		padding = { left = 10, right = 10, top = 10, bottom = 10 },
		place = center,
	},
}

function M.popup(config, title)
	local popup = popups[title]
	config.initial_cols = popup.cols
	config.initial_rows = popup.rows
	config.window_padding = popup.padding
	config.window_decorations = "NONE" -- borderless, so yabai doesn't tile it
	config.enable_tab_bar = false
	config.exit_behavior = "Close"
	config.window_close_confirmation = "NeverPrompt"
	-- Popups start outside a login shell, so add Homebrew for nvim's tools
	config.set_environment_variables = { PATH = "/opt/homebrew/bin:" .. (os.getenv("PATH") or "/usr/bin:/bin") }

	wezterm.on("format-window-title", function()
		return title
	end)

	wezterm.on("gui-startup", function(cmd)
		local _, pane, window = wezterm.mux.spawn_window(cmd or {})
		local gui = window:gui_window()
		gui:perform_action(wezterm.action.ToggleAlwaysOnTop, pane)
		local screen = wezterm.gui.screens().active
		gui:set_position(popup.place(screen, gui:get_dimensions()))
	end)
end

return M
