-- Helper functions
function toggle(bool)
	return not bool and true or false
end

function copyTable(t)
	local new = {}
	for k, v in pairs(t) do
		new[k] = v
	end
	return new
end

function mergeTables(t1, t2, preserve)
	if preserve == nil then
		preserve = true
	end
	if preserve then
		t1 = copyTable(t1)
	end
	for k, v in pairs(t2) do
		if type(t1[k]) == "table" and type(v) == "table" then
			t1[k] = mergeTables(t1[k], v)
		else
			t1[k] = v
		end
	end
	return t1
end

function strSplit(inputstr, sep)
	-- if sep is null, set it as space
	if sep == nil then
		sep = "%s"
	end
	-- define an array
	local t = {}
	-- split string based on sep
	for str in string.gmatch(inputstr, "([^" .. sep .. "]+)") do
		-- insert the substring in table
		table.insert(t, str)
	end
	-- return the array
	return t
end

-- Debug
function log(sender, message)
	print("[" .. sender .. "] " .. message)
	return nil
end

function dump(o)
	if type(o) == "table" then
		local s = "{ "
		for k, v in pairs(o) do
			k_str = k
			if type(k) ~= "number" then
				k_str = '"' .. k .. '"'
			end
			s = s .. "[" .. k_str .. "] = " .. dump(v) .. ","
		end
		return s .. "} "
	else
		return tostring(o)
	end
end

-- Os
function fetchConfig(cfg_path, default_cfg)
	local user_config = {} -- to keep it separate from the global env
	-- Fall back to _G for undefined variables (e.g. menu_items, os.getenv)
	setmetatable(user_config, { __index = _G })
	local config_file, err = loadfile(cfg_path, "t", user_config)

	if config_file then
		config_file() -- run the chunk

		default_cfg = mergeTables(default_cfg, user_config)
	else
		log("lua-main", "No user config loaded: " .. err)
	end

	return default_cfg
end

function shellEval(cmd)
	local f = io.popen(cmd)
	local result = f:read("*a")
	f:close()
	return result:match("^(.-)%s*$")
end

function macOSversion()
	return strSplit(shellEval("sw_vers -productVersion"), ".")
end

function cmdPath(cmd)
	local result = shellEval(string.format("command -v %s 2>/dev/null", cmd))
	if result == "" then
		result = nil
	end
	return result
end

-- Clicks the first macOS menu bar extra found from a list of AXIdentifiers,
-- e.g. { "com.apple.menuextra.focusmode", "com.apple.menuextra.controlcenter" }.
-- On macOS 27 the system extras belong to MenuBarAgent, which the menus
-- helper can't see; matching on the identifier also survives reordering.
-- With `option` set, Option is held during the click (e.g. the Sound extra
-- then lists input devices).
function clickMenuExtra(identifiers, option)
	local wanted = {}
	for _, id in ipairs(identifiers) do
		table.insert(wanted, '"' .. id .. '"')
	end
	local script = [[osascript -e '
		tell application "System Events" to tell process "MenuBarAgent"
			set found to {}
			repeat with g in every group of menu bar 1
				repeat with theItem in every menu bar item of g
					try
						set end of found to {value of attribute "AXIdentifier" of theItem, contents of theItem}
					end try
				end repeat
			end repeat
			repeat with wantedId in {]] .. table.concat(wanted, ", ") .. [[}
				repeat with pair in found
					if item 1 of pair is (contents of wantedId) then
						click item 2 of pair
						return
					end if
				end repeat
			end repeat
		end tell
	']]
	if option then
		local key = [[osascript -e 'tell application "System Events" to key %s option']]
		script = string.format(key, "down") .. "; " .. script .. "; " .. string.format(key, "up")
	end
	sbar.exec(script)
end

-- Sketchybar
function perfbc()
	if config.perfbc then
		sbar.begin_config()
	end
end

function perfec()
	if config.perfbc then
		sbar.end_config()
	end
end

function sequencedAnimation(item, curve, duration, anim_before, anim, anim_after, animate)
	if animate and config.animate then
		if anim_before then
			item:set(anim_before)
		end
		if anim then
			sbar.animate(curve, duration, function()
				item:set(anim)
			end)
		end
		if anim_after then
			sbar.delay((0.0 + duration) / 60, function()
				item:set(anim_after)
			end)
		end
	else
		local properties = anim_before or anim or anim_after

		if anim then
			mergeTables(properties, anim, false)
		end
		if anim_after then
			mergeTables(properties, anim_after, false)
		end

		item:set(properties)
	end
end
