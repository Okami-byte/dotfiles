-- Keep awake: stops the Mac and its display from sleeping while it's on.
--
-- Left click:  on until clicked again.
-- Right click: on for an hour, then off by itself.
--
-- Runs `caffeinate`, nothing else. No polling: the shell that starts it
-- triggers "caffeinate_change" when it starts and when it ends.
-- The pid file lets a reloaded bar pick up a caffeinate that is still running.

local mod = {}

local PID_FILE = "${TMPDIR}/sketchybar/caffeinate_pid"
local TIMED_SECONDS = 60 * 60

-- -d display, -i idle sleep, -m disk sleep, -s system sleep (on power)
local CAFFEINATE = "caffeinate -dims"

-- Setup ----------------------------------------------------------------------
function mod.setup(icons, palette)
	mod.look = {
		off = { icon = { string = icons.caffeinate.off, color = palette.text.muted } },
		on = { icon = { string = icons.caffeinate.on, color = palette.colors.yellow } },
	}

	mod.properties = mergeTables({
		position = "right",
		updates = true, -- the timer can end while the zone is collapsed
		label = { drawing = false },
	}, mod.look.off)
	mod.event = "caffeinate_change"

	return mod
end

-- The caffeinate we started, if it still runs: prints its pid, else nothing
local RUNNING = "pid=$(cat " .. PID_FILE .. " 2>/dev/null) && ps -p $pid -o comm= | grep -q caffeinate && echo $pid"

-- Calls back with true when our caffeinate is running
local function isRunning(callback)
	sbar.exec(RUNNING, function(pid)
		callback(tostring(pid or ""):match("%d+") ~= nil)
	end)
end

local function refresh()
	isRunning(function(on)
		mod.item:set(on and mod.look.on or mod.look.off)
	end)
end

-- The shell triggers the event twice: once the pid is written (on) and once
-- caffeinate exits (off), so the bar never reads a half-written state.
local function start(seconds)
	local cmd = CAFFEINATE .. (seconds and (" -t " .. seconds) or "")
	local trigger = "sketchybar --trigger " .. mod.event
	sbar.exec(table.concat({
		"mkdir -p ${TMPDIR}/sketchybar; (",
		cmd .. " & echo $! > " .. PID_FILE .. "; " .. trigger .. ";",
		"wait; rm -f " .. PID_FILE .. "; " .. trigger,
		") > /dev/null 2>&1 &",
	}, " "))
end

local function stop()
	sbar.exec(RUNNING .. " | xargs kill") -- its shell then triggers the event
end

-- Load -----------------------------------------------------------------------
function mod.load(icons, palette)
	sbar.add("event", mod.event)
	mod.item = sbar.add("item", mod.properties)

	mod.item:subscribe({ mod.event, "forced", "system_woke" }, refresh)
	mod.item:subscribe("mouse.clicked", function(env)
		isRunning(function(on)
			if on then
				stop()
			else
				start(env.INFO.button == "right" and TIMED_SECONDS or nil)
			end
		end)
	end)

	return mod
end

return mod
