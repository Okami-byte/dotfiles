-- Front-app item behaviour shared by items/spaces.lua and items/spaces_icons.lua
-- (yabai and rift).
--
-- Shows the focused app's icon and name. When the focused window is part of a
-- stack, the label gets its position appended, e.g. "kitty  2/3".
-- Updates on front_app_switched and on the window manager's focus events
-- (yabairc's window_focus signal, rift's focused_window_changed / layout_changed),
-- so cycling through a stack of the same app updates too.

local app_icons = require("helpers.app_icons")

local M = {}

local function sameFrame(a, b)
	return a.x == b.x and a.y == b.y and a.w == b.w and a.h == b.h
end

local function update(item, app)
	sbar.exec((execs.yabai or "yabai") .. " -m query --windows --space", function(windows)
		local label = app
		local focused
		if type(windows) == "table" then
			for _, w in ipairs(windows) do
				if w["has-focus"] then
					focused = w
					break
				end
			end
		end

		if focused then
			app = app or focused.app
			label = app
			local index = focused["stack-index"] or 0
			if index > 0 then
				local count = 0
				for _, w in ipairs(windows) do
					if (w["stack-index"] or 0) > 0 and sameFrame(w.frame, focused.frame) then
						count = count + 1
					end
				end
				label = string.format("%s  %d/%d", app, index, count)
			end
		end

		if label then
			item:set({
				icon = { string = app_icons[app] or app_icons["Default"] },
				label = { string = label },
			})
		end
	end)
end

-- ── rift ──────────────────────────────────────────────────────────────────

local function setLabel(item, app, label)
	if app then
		item:set({
			icon = { string = app_icons[app] or app_icons["Default"] },
			label = { string = label or app },
		})
	end
end

-- The stack holding window `id` in rift's layout tree: returns position, count.
-- (Frames can't be used: rift parks hidden stack members without updating them.)
local function riftStackPos(node, id)
	if type(node) ~= "table" then
		return nil
	end
	if (node.layout_kind or ""):find("stack") then
		-- rift lists the visible member last, so rank members by window id instead
		-- to get a fixed order (same order rift/scripts/stack_cycle.sh steps through)
		local ids, member = {}, false
		for _, child in ipairs(node.children or {}) do
			local w = child.window_id
			if w then
				table.insert(ids, w.pid * 2 ^ 32 + w.idx)
				member = member or (w.pid == id.pid and w.idx == id.idx)
			end
		end
		if member and #ids > 1 then
			table.sort(ids)
			local key = id.pid * 2 ^ 32 + id.idx
			for i, v in ipairs(ids) do
				if v == key then
					return i, #ids
				end
			end
		end
	end
	for _, child in ipairs(node.children or {}) do
		local pos, count = riftStackPos(child, id)
		if pos then
			return pos, count
		end
	end
end

local function riftUpdate(item, app)
	sbar.exec(execs.rift .. " query layout 2>/dev/null", function(layout)
		local focused = type(layout) == "table" and layout.focused_window
		sbar.exec(execs.rift .. " query workspaces 2>/dev/null", function(workspaces)
			if type(workspaces) == "table" then
				for _, ws in ipairs(workspaces) do
					for _, w in ipairs(ws.is_active and ws.windows or {}) do
						if w.is_focused then
							app = app or w.app_name
						end
					end
				end
			end
			local pos, count
			if focused then
				pos, count = riftStackPos(layout.container_tree, focused)
			end
			setLabel(item, app, pos and app and string.format("%s  %d/%d", app, pos, count) or app)
		end)
	end)
end

function M.attach(item)
	if config.window_manager == "rift" then
		for _, event in ipairs({ "rift_focus_changed", "rift_layout_changed" }) do
			sbar.add("event", event)
		end
		item:subscribe("front_app_switched", function(env)
			riftUpdate(item, env.INFO)
		end)
		item:subscribe({ "rift_focus_changed", "rift_layout_changed" }, function()
			riftUpdate(item, nil)
		end)
		return
	end

	sbar.add("event", "window_focus") -- triggered by the window_focused signal in yabairc
	item:subscribe("front_app_switched", function(env)
		update(item, env.INFO)
	end)
	item:subscribe("window_focus", function()
		update(item, nil)
	end)
end

return M
