-- Home server health: one rack icon for all your servers, checked every
-- minute by timing a TCP connect to each one's SSH port.
--
-- Bar:   cyan when every server answers, yellow when one is slow, red with a
--        count when any is down. With NetBird installed, its state is checked
--        too: when it has dropped the bar says "VPN" in orange, not "all
--        down", since the servers are fine and it's your link that isn't.
-- Click: popup with each server, its status dot and latency; clicking a row
--        opens an SSH session to it. The footer shows NetBird's state; click
--        it to reconnect. Right click on the bar: check again now.
-- When nothing answers, it checks again after RETRY_SECS rather than waiting
-- a whole minute, to ride out a VPN reconnect.
--
-- Servers are SSH aliases from ~/.ssh/config, listed in config.lua:
--   servers = { "homelab", "vps" }
-- so no address lives in this repo. helpers/server_check.py does the work.

local popup = require("helpers/popup")

local mod = {}

local UPDATE_FREQ = 60 -- seconds
local RETRY_SECS = 10 -- nothing answered: look again this soon
local SLOW_MS = 500 -- remote over NetBird is ~50-200 ms, so only flag the real lag
local POPUP_WIDTH = 220

local function shq(s)
	return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

-- Setup ----------------------------------------------------------------------
function mod.setup(icons, palette)
	mod.servers = config.servers or {}

	mod.status = {
		up = { color = palette.colors.cyan },
		slow = { color = palette.colors.yellow },
		down = { color = palette.colors.red },
		offline = { color = palette.colors.orange }, -- VPN dropped
		unknown = { color = palette.text.muted },
	}

	mod.properties = {
		position = "right",
		updates = true, -- keep watching while the zone is collapsed
		update_freq = UPDATE_FREQ,
		icon = {
			string = icons.servers.rack,
			font = { family = icons.nerd_font, style = "Regular", size = 15.0 },
			color = mod.status.unknown.color,
		},
		label = { drawing = false },
		popup = {
			align = "center",
			background = {
				color = palette.popup.background,
				corner_radius = 10,
				border_width = 1,
				border_color = palette.zone.border,
			},
		},
	}

	return mod
end

local function statusOf(server)
	if not server.up then
		return "down"
	end
	return server.ms and server.ms > SLOW_MS and "slow" or "up"
end

-- Worst status wins the bar: down > slow > up. A dropped VPN wins over all.
local function setBar(servers, down, vpn_down)
	local worst = "up"
	for _, s in ipairs(servers) do
		local st = statusOf(s)
		if st == "down" or (st == "slow" and worst == "up") then
			worst = st
		end
	end
	if vpn_down then
		mod.item:set({
			icon = { color = mod.status.offline.color },
			label = { drawing = true, string = "VPN" },
		})
		return
	end
	mod.item:set({
		icon = { color = mod.status[worst].color },
		label = { drawing = down > 0, string = tostring(down) },
	})
end

local function setRows(servers, vpn_down)
	for i, row in ipairs(mod.rows) do
		local s = servers[i]
		if s then
			local st = (vpn_down and not s.up) and "offline" or statusOf(s)
			local detail = s.up and (s.ms .. " ms") or (vpn_down and "unreachable" or "down")
			row:set({
				icon = { color = mod.status[st].color },
				label = { string = s.name .. "  ·  " .. detail },
			})
		end
	end
end

local function setFooter(vpn)
	local checked = "Checked " .. os.date("%H:%M")
	if not vpn then
		mod.footer:set({ label = { string = checked } })
	elseif vpn.connected then
		mod.footer:set({ label = { string = vpn.name .. " connected  ·  " .. checked } })
	else
		mod.footer:set({ label = { string = vpn.name .. " disconnected  ·  click to reconnect" } })
	end
end

local check -- defined below; the retry calls it

local function onResult(result)
	if type(result) ~= "table" or not result.servers then
		mod.item:set({ icon = { color = mod.status.unknown.color } })
		return
	end
	local vpn = result.vpn
	local vpn_down = vpn ~= nil and not vpn.connected
	setBar(result.servers, result.down or 0, vpn_down)
	setRows(result.servers, vpn_down)
	setFooter(vpn)
	mod.vpn_down = vpn_down

	-- Nothing answered: probably the link, not the servers. Look again soon,
	-- once (the next routine check resets this).
	local all_down = (result.down or 0) == #result.servers
	if all_down and not mod.retrying then
		mod.retrying = true
		sbar.delay(RETRY_SECS, check)
	elseif not all_down then
		mod.retrying = false
	end
end

check = function()
	local args = {}
	if execs.netbird then
		table.insert(args, "--netbird " .. shq(execs.netbird))
	end
	for _, name in ipairs(mod.servers) do
		table.insert(args, shq(name))
	end
	sbar.exec("./helpers/server_check.py " .. table.concat(args, " "), onResult)
end

-- Reconnects NetBird, then checks again once it has had time to come up
local function reconnect()
	if not execs.netbird then
		return
	end
	mod.footer:set({ label = { string = "Reconnecting…" } })
	sbar.exec(shq(execs.netbird) .. " up > /dev/null 2>&1", function()
		sbar.delay(3, check)
	end)
end

-- Opens an SSH session to the server in a new terminal window
local function connect(name)
	if execs.wezterm then
		sbar.exec(execs.wezterm .. " start -- ssh " .. shq(name) .. " > /dev/null 2>&1 &")
	else
		sbar.exec("open " .. shq("ssh://" .. name))
	end
end

local function addRows(icons, palette)
	mod.rows = {}
	for i, name in ipairs(mod.servers) do
		local row = sbar.add("item", {
			position = "popup." .. mod.item.name,
			icon = {
				string = icons.servers.dot,
				font = { size = 9.0 },
				color = mod.status.unknown.color,
				width = 22,
				align = "center",
			},
			label = { string = name, width = POPUP_WIDTH - 22 },
			background = { color = 0x00000000 },
		})
		row:subscribe("mouse.clicked", function()
			popup.hide(mod.item)
			connect(name)
		end)
		mod.rows[i] = row
	end

	mod.footer = sbar.add("item", {
		position = "popup." .. mod.item.name,
		icon = { drawing = false },
		label = {
			string = "Not checked yet",
			color = palette.text.muted,
			font = { size = 10.0 },
			width = POPUP_WIDTH,
			align = "center",
		},
		background = { color = 0x00000000 },
	})
	mod.footer:subscribe("mouse.clicked", function()
		if mod.vpn_down then
			reconnect()
		else
			check()
		end
	end)
end

-- Load -----------------------------------------------------------------------
function mod.load(icons, palette)
	if #mod.servers == 0 then
		log("servers", 'No servers: add servers = { "<ssh alias>", ... } to config.lua')
		return mod
	end

	mod.item = sbar.add("item", mod.properties)
	popup.register(mod.item)
	addRows(icons, palette)

	mod.item:subscribe({ "routine", "forced", "system_woke" }, check)
	mod.item:subscribe("mouse.clicked", function(env)
		if env.INFO.button == "right" then
			check()
		else
			popup.toggle(mod.item, check)
		end
	end)
	popup.auto_hide(mod.item)

	return mod
end

return mod
