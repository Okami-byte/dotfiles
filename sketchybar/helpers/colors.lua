local mod = {}

local tpf_mask = 0x1000000

local function colorTp(base_color, tpf)
	if tpf < 0 then
		tpf = 0
	elseif tpf > 255 then
		tpf = 255
	end
	return base_color + tpf * tpf_mask
end

local function resolvePalette(p, tpf)
	local t = {}
	for k, v in pairs(p) do
		if type(v) == "table" then
			t[k] = resolvePalette(v, tpf)
		elseif type(v) == "function" then
			t[k] = v(tpf, colorTp)
		else
			t[k] = v
		end
	end
	return t
end

local palettes = {
	["rose_pine"] = {
		bar = {
			background = function(tpf, f)
				return f(0x161616, tpf - 35)
			end,
			border = function(tpf, f)
				return f(0x808080, tpf - 20)
			end,
		},
		text = {
			primary = 0xffe0def4,
			subtle = 0xff908caa,
			muted = 0xff6e6a86,
		},
		zone = {
			background = function(tpf, f)
				return f(0x393552, tpf - 50)
			end,
			border = function(tpf, f)
				return f(0x44415a, tpf - 20)
			end,
			overlay = 0xff56526e,
		},
		colors = {
			red = 0xffeb6f92,
			orange = 0xffea9a97,
			yellow = 0xfff6c177,
			blue = 0xff3e8fb0,
			cyan = 0xff9ccfd8,
			purple = 0xffc4a7e7,
			black = 0xff000000,
		},
	},

	-- Light counterpart of rose_pine, taken from kitty/light-theme.auto.conf
	["rose_pine_dawn"] = {
		bar = {
			background = function(tpf, f)
				return f(0xfaf4ed, tpf - 35) -- base
			end,
			border = function(tpf, f)
				return f(0xcecacd, tpf - 20) -- highlight high
			end,
		},
		text = {
			primary = 0xff575279, -- text
			subtle = 0xff797593, -- subtle
			muted = 0xff9893a5, -- muted
		},
		zone = {
			background = function(tpf, f)
				return f(0xf2e9e1, tpf - 50) -- overlay
			end,
			border = function(tpf, f)
				return f(0xdfdad9, tpf - 20) -- highlight med
			end,
			overlay = 0xffdfdad9, -- highlight med
		},
		popup = {
			background = 0xfffffaf3, -- surface
		},
		colors = {
			red = 0xffb4637a, -- love
			orange = 0xffd7827e, -- rose
			yellow = 0xffea9d34, -- gold
			blue = 0xff286983, -- pine
			cyan = 0xff56949f, -- foam
			purple = 0xff907aa9, -- iris
			black = 0xfff2e9e1,
		},
	},

	["catppuccin_mocha"] = {
		bar = {
			background = function(tpf, f)
				return f(0x1f2027, tpf)
			end,
			border = function(tpf, f)
				return f(0x45475a, tpf)
			end,
		},
		text = {
			primary = 0xffcdd6f4,
			subtle = 0xff908caa,
			muted = 0xff6e6a86,
		},
		zone = {
			background = function(tpf, f)
				return f(0x313244, tpf - 50)
			end,
			border = function(tpf, f)
				return f(0x45475a, tpf - 20)
			end,
			overlay = 0xff585b70,
		},
		colors = {
			red = 0xfff38ba8,
			orange = 0xffeba0ac,
			yellow = 0xfff9e2af,
			blue = 0xff89b4fa,
			cyan = 0xff89dceb,
			purple = 0xffcba6f7,
			black = 0xff11111b,
		},
	},

	["catppuccin_latte"] = {
		bar = {
			background = function(tpf, f)
				return f(0xcdd0da, tpf - 80)
			end,
			border = function(tpf, f)
				return f(0xbcc0cc, tpf - 40)
			end,
		},
		text = {
			primary = 0xff4c4f69,
			subtle = 0xff6c6f85,
			muted = 0xff8c8fa1,
		},
		zone = {
			background = function(tpf, f)
				return f(0xbcc0cc, tpf - 80)
			end,
			border = function(tpf, f)
				return f(0xcdd0da, tpf - 40)
			end,
			overlay = 0xffacb0be,
		},
		colors = {
			red = 0xffd20f39,
			orange = 0xfffe640b,
			yellow = 0xffdf8e1d,
			blue = 0xff209fb5,
			cyan = 0xff179299,
			purple = 0xff8839ef,
			black = 0xffdce0e8,
		},
	},

	["catppuccin_frappe"] = {
		bar = {
			background = function(tpf, f)
				return f(0x414559, tpf)
			end,
			border = function(tpf, f)
				return f(0x51576d, tpf)
			end,
		},
		text = {
			primary = 0xffc6d0f5,
			subtle = 0xff949cbb,
			muted = 0xff737994,
		},
		zone = {
			background = function(tpf, f)
				return f(0x51576d, tpf - 50)
			end,
			border = function(tpf, f)
				return f(0x414559, tpf - 20)
			end,
			overlay = 0xff626880,
		},
		colors = {
			red = 0xffe78284,
			orange = 0xfff4b8e4,
			yellow = 0xffe5c890,
			blue = 0xff8caaee,
			cyan = 0xff81c8be,
			purple = 0xffca9ee6,
			black = 0xff232634,
		},
	},

	["kopicat"] = {
		bar = {
			background = function(tpf, f)
				return f(0x202027, tpf)
			end,
			border = function(tpf, f)
				return f(0x45475a, tpf)
			end,
		},
		text = {
			primary = 0xfffcfcfa,
			subtle = 0xff908caa,
			muted = 0xff6e6a86,
		},
		zone = {
			background = function(tpf, f)
				return f(0x30303b, tpf - 50)
			end,
			border = function(tpf, f)
				return f(0x3a3d4b, tpf - 20)
			end,
			overlay = 0xff535763,
		},
		colors = {
			red = 0xffff657a,
			orange = 0xffff9b5e,
			yellow = 0xffeccc81,
			blue = 0xff5d81ab,
			cyan = 0xff9cd1bb,
			purple = 0xffb18eab,
			black = 0xff171719,
		},
	},

	["kanagawa"] = {
		bar = {
			background = function(tpf, f)
				return f(0x363646, tpf)
			end,
			border = function(tpf, f)
				return f(0x585873, tpf)
			end,
		},
		text = {
			primary = 0xffd5d0ba,
			subtle = 0xff8c8c8c,
			muted = 0xff72727f,
		},
		zone = {
			background = function(tpf, f)
				return f(0x585873, tpf - 50)
			end,
			border = function(tpf, f)
				return f(0x363646, tpf - 20)
			end,
			overlay = 0xff414156,
		},
		colors = {
			red = 0xffc34043,
			orange = 0xffd27e99,
			yellow = 0xffe6c384,
			blue = 0xff7e9cd8,
			cyan = 0xff6a9589,
			purple = 0xffd67cc8,
			black = 0xff16161d,
		},
	},

	["tokyo_night"] = {
		bar = {
			background = function(tpf, f)
				return f(0x292e42, tpf)
			end,
			border = function(tpf, f)
				return f(0x414868, tpf)
			end,
		},
		text = {
			primary = 0xffc0caf5,
			subtle = 0xff565f89,
			muted = 0xff3b4261,
		},
		zone = {
			background = function(tpf, f)
				return f(0x414868, tpf - 50)
			end,
			border = function(tpf, f)
				return f(0x292e42, tpf - 20)
			end,
			overlay = 0xff3b4261,
		},
		colors = {
			red = 0xfff7768e,
			orange = 0xffffb86c,
			yellow = 0xffffb86c,
			blue = 0xff7aa2f7,
			cyan = 0xff7dcfff,
			purple = 0xffbb9af7,
			black = 0xff0f0f14,
		},
	},

	["solarized_osaka"] = {
		bar = {
			background = function(tpf, f)
				return f(0x073642, tpf)
			end,
			border = function(tpf, f)
				return f(0x586e75, tpf)
			end,
		},
		text = {
			primary = 0xffeee8d5,
			subtle = 0xff839496,
			muted = 0xff657b83,
		},
		zone = {
			background = function(tpf, f)
				return f(0x586e75, tpf - 50)
			end,
			border = function(tpf, f)
				return f(0x073642, tpf - 20)
			end,
			overlay = 0xff0f3b47,
		},
		colors = {
			red = 0xffdc322f,
			orange = 0xffd33682,
			yellow = 0xffb58900,
			blue = 0xff268bd2,
			cyan = 0xff2aa198,
			purple = 0xff6c71c4,
			black = 0xff00141a,
		},
	},
}

function mod.getColorPalette(name, base_tpf)
	local palette = palettes[name]
	if not palette then
		error("Unknown palette: " .. name)
	end
	local resolved = resolvePalette(palette, base_tpf)
	-- Popups were hardcoded dark; light palettes override this
	resolved.popup = resolved.popup or {}
	resolved.popup.background = resolved.popup.background or 0xff101010
	return resolved
end

-- Returns true when macOS is in dark mode
function mod.isDarkMode()
	return shellEval("defaults read -g AppleInterfaceStyle 2>/dev/null") == "Dark"
end

-- Picks the palette name from config: auto switching uses theme_dark/theme_light,
-- otherwise the fixed `theme` is used
function mod.resolveThemeName(cfg)
	if cfg.auto_theme then
		return mod.isDarkMode() and cfg.theme_dark or cfg.theme_light
	end
	return cfg.theme
end

return mod
