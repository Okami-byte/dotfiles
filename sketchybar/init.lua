-- Imports
require("helpers")

-- Globals
os_version = macOSversion()

-- Native menu bar extras, clicked with clickMenuExtra(item.ids). `ids` are
-- AXIdentifiers tried in order; the first one present in the menu bar wins.
-- A module set to "Don't Show in Menu Bar" has no extra to click, so each
-- ends with Control Center, which holds the same controls.
-- `alias` is the window name sketchybar's alias items use (controls.lua).
local CONTROL_CENTER = "com.apple.menuextra.controlcenter"
local function extra(ids, alias)
	table.insert(ids, CONTROL_CENTER)
	return { ids = ids, alias = alias }
end

menu_items = {
	control_center = { ids = { CONTROL_CENTER }, alias = "Control Center,BentoBox-0" },
	clock = extra({ "com.apple.menuextra.clock" }),
	sound = extra({ "com.apple.menuextra.sound" }, "Control Center,Sound"),
	video = extra({ "com.apple.menuextra.audiovideo" }),
	wifi = extra({ "com.apple.menuextra.wifi" }, "Control Center,WiFi"),
	battery = extra({ "com.apple.menuextra.battery" }, "Control Center,Battery"),
	display = extra({ "com.apple.menuextra.display" }, "Control Center,Display"),
	user_switcher = extra({ "com.apple.menuextra.user" }, "Control Center,UserSwitcher"),
	bluetooth = extra({ "com.apple.menuextra.bluetooth" }, "Control Center,Bluetooth"),
	-- While media plays, macOS 27 can show a Live Activity pill in place of the Now Playing extra
	media_player = extra({
		"com.apple.menuextra.now-playing",
		"live-activity-pill-com.apple.MediaRemoteUIService",
	}, "Control Center,NowPlaying"),
	focus_mode = extra({ "com.apple.menuextra.focusmode" }, "Control Center,Focus"),
}

-- Fetch config with given defaults
config = fetchConfig(os.getenv("SKETCHYBAR_CONFIG") or "./config.lua", { -- Look & feel
	theme = "rose_pine", -- used when auto_theme is false
	auto_theme = false, -- follow macOS light/dark mode
	theme_dark = "rose_pine",
	theme_light = "rose_pine_dawn",
	transparency = true,
	bar_look = "default",
	font = "SF Pro",
	animate = true,

	-- Behaviour
	controls = {}, -- menu_items entries mirrored as alias items (aliases can't see macOS 27's MenuBarAgent extras)

	-- Technical
	window_manager = "auto", -- "auto" asks scripts/wm.sh which of yabai / rift is active
	notch_width = 180,
	cpu_update_freq = 2,
	agent_mux = "tmux", -- where the agents item reads agent status: "tmux", "herdr" or "rex"
	agent_terminal = "WezTerm", -- app brought forward when clicking an agent row
	perfbc = true, -- Allow command bundling for improved performance
	display_groups = {},
	execs = {}, -- Overrides for executables
})

execs = mergeTables({
	menubar = cmdPath("menubar") or "./helpers/menus/bin/menus",
	ft_haptic = cmdPath("ft-haptic") or "./helpers/ft-haptic",
	media_control = cmdPath("media-control") or log("lua-main", "No media-control in path"),
	icon_map = cmdPath("icon_map.sh") or "./helper/icon_map.sh",
	bd_cli = cmdPath("betterdisplaycli") or log("lua-main", "No betterdisplaycli in path"),
	identify = cmdPath("identify") or log("lua-main", "No imagemagick in path"),
	magick = cmdPath("magick") or cmdPath("convert") or log("lua-main", "No imagemagick in path"),
	yabai = cmdPath("yabai") or log("lua-main", "No yabai in path"),
	rift = cmdPath("rift-cli") or "/opt/homebrew/bin/rift-cli",
	herdr = cmdPath("herdr") or log("lua-main", "No herdr in path"),
	wezterm = cmdPath("wezterm"),
	-- netbird installs to /usr/local/bin, which sketchybar's PATH may not have
	netbird = cmdPath("netbird") or (function()
		local p = "/usr/local/bin/netbird"
		local f = io.open(p, "r")
		return f and f:close() and p
	end)(),
	macmon = cmdPath("macmon") or log("lua-main", "No macmon in path"),
	blueutil = cmdPath("blueutil") or "/opt/homebrew/bin/blueutil",
	tmux = cmdPath("tmux") or log("lua-main", "No tmux in path"),
	sesh = cmdPath("sesh") or log("lua-main", "No sesh in path"),
	-- rex is only on PATH inside Rex terminals; fall back to the server bundle
	rex = cmdPath("rex") or (function()
		local p = os.getenv("HOME")
			.. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
		local f = io.open(p, "r")
		return f and f:close() and p
	end)() or log("lua-main", "No rex in path"),
}, config.execs)

-- "auto": follow whichever window manager scripts/wm.sh reports (it switches
-- between yabai and rift and reloads the bar)
if config.window_manager == "auto" then
	local wm = shellEval(os.getenv("HOME") .. "/.dotfiles/scripts/wm.sh current 2>/dev/null"):match("%a+")
	config.window_manager = wm or "yabai"
	log("lua-main", "window manager: " .. config.window_manager)
end

local colors = require("helpers/colors")
local palette = colors.getColorPalette(colors.resolveThemeName(config), config.transparency and 180 or 1000) -- Put a huge alpha value to prevent adjusts
local icons = require("helpers/icons")

-- Configure bar properties
local bar = require("bar").setup(palette)
local zones = require("zones").setup(bar, icons, palette)
local items = require("items").setup(bar, zones, icons, palette)

bar.load()
items.load(zones, icons, palette)
zones.load(icons)

-- Reload the bar when macOS switches between light and dark mode, so the
-- palette is picked again from theme_light / theme_dark
if config.auto_theme then
	sbar.add("event", "appearance_change", "AppleInterfaceThemeChangedNotification")
	local watcher = sbar.add("item", "appearance_watcher", { drawing = false, updates = true })
	watcher:subscribe("appearance_change", function()
		-- Short delay so the new AppleInterfaceStyle value is readable on reload
		sbar.delay(0.5, function()
			sbar.exec("sketchybar --reload")
		end)
	end)
end
