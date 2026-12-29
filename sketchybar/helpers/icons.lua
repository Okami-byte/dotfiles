return {
	nerd_font = "JetBrainsMonoNL Nerd Font", -- for glyphs SF Symbols lacks (agents, ethernet)
	logo = {
		cmd = "􀆔",
		apple = "􀣺",
	},
	mic = {
		high = "􀊱",
		low = "􀊰",
		muted = "􀊳",
	},
	camera = {
		active = "􀍉",
		inactive = "􀍍",
	},
	speaker = {
		loud = "􀊩",
		normal = "􀊧",
		mid = "􀊥",
		quiet = "􀊡",
		muted = "􀊣",
	},
	battery = {
		ac = "􀢋",
		p100 = "􀛨",
		p75 = "􀺸",
		p50 = "􀺶",
		p25 = "􀛩",
		p0 = "􀛪",
	},
	bluetooth = {
		on = "󰂯",
		off = "󰂲",
	},
	wifi = {
		disconnected = "􀙈",
		error = "􀙥",
		connected = "􀙇",
		hotspot = "􀉤",
		ethernet = "󰈀",
	},
	display = {
		default = "􀢹",
	},
	zones = {
		expended = {
			string = "|",
			font = { style = "Semibold", size = 16.0 },
			padding_right = 5,
			padding_left = 3,
			y_offset = 2,
		},
		collapsed = {
			string = "􀯶",
			font = { style = "Semibold", size = 15.0 },
			padding_right = 4,
			padding_left = 4,
			y_offset = 1,
		},
	},
	seperator = {
		inactive = "",
		active = "",
	},
	player = {
		pause = "􀊆",
		play = "􀊄",
	},
	-- Same glyphs as herdr/agent-icons.sh so the bar matches the herdr sidebar.
	agents = {
		working = "\u{edf7}",
		blocked = "\u{f169d}",
		done = "\u{f171a}",
		idle = "\u{f16a0}",
		unknown = "\u{f16a2}",
		none = "\u{f16a7}",
	},
	-- Focus modes, keyed by the SF Symbol name macOS gives each mode
	focus = {
		off = "\u{1001B9}", -- moon
		default = "\u{1001BA}", -- moon.fill (any mode not listed below)
		["moon.fill"] = "\u{1001BA}",
		["moon.zzz.fill"] = "\u{1001BE}",
		["bed.double.fill"] = "\u{10066A}",
		["car.fill"] = "\u{100658}",
		["person.fill"] = "\u{10026A}",
		["books.vertical.fill"] = "\u{100B13}",
		["sunset.fill"] = "\u{1001B4}",
		-- TODO: ["person.lanyardcard.fill"] = "", -- Work
	},
	caffeinate = {
		off = "\u{100E18}", -- cup.and.saucer
		on = "\u{100E19}", -- cup.and.saucer.fill
	},
	dot = "\u{100001}", -- circle.fill: status dot in popup rows
	servers = "\u{F048B}", -- Nerd Font md-server
	reminders = "\u{F0AE}", -- Nerd Font fa-tasks
	pkg = "􀐛",
	user = "􀅷",
	control_center = "􀜊",
}
