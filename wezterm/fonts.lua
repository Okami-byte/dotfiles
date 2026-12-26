-- Fonts shared by every WezTerm window. appearance.lua applies them.
-- The main terminal sets its own font_size in wezterm.lua.
local wezterm = require("wezterm")

local M = {}

-- Font size in the popups
M.popup_size = 13

function M.apply(config)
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

return M
