-- Yabai state flash: sits to the right of the front-app pill and briefly shows
-- the layout of where you just landed (bsp, stack, float, zoom) as a colored
-- icon + word, then slides away after a couple of seconds.
--
-- Flashes on every space change, and on window focus only when the state is
-- different from the last one shown (so moving between tiled windows is quiet).
-- skhd layout keys send `sketchybar --trigger window_focus` so toggling
-- float/zoom/stack/bsp flashes too.
--
-- With rift (config.window_manager == "rift") the same flash reads rift's layout
-- query and follows its workspace / focus / layout events instead.

local M = {}

local HOLD = 1.2 -- seconds the flash stays visible

-- Nerd Font (Font Awesome) glyphs
local ICONS = {
	bsp = "\u{F009}", -- th-large
	stack = "\u{F24D}", -- clone
	float = "\u{F2D2}", -- window-restore
	zoom = "\u{F065}", -- expand
}

local function stateOf(space, win)
	if type(win) == "table" and win.id then
		if win["has-fullscreen-zoom"] or win["has-parent-zoom"] then
			return "zoom"
		end
		if win["is-floating"] then
			return "float"
		end
		if (win["stack-index"] or 0) > 0 then
			return "stack"
		end
	end
	local layout = type(space) == "table" and space.type or nil
	if layout == "stack" or layout == "float" then
		return layout
	end
	return "bsp"
end

-- rift: the node for window `id` in the layout tree, and whether its parent is a stack
local function riftFind(node, id, in_stack)
	if type(node) ~= "table" then
		return nil
	end
	local w = node.window_id
	if w and w.pid == id.pid and w.idx == id.idx then
		return node, in_stack
	end
	local stack = (node.layout_kind or ""):find("stack") ~= nil
	for _, child in ipairs(node.children or {}) do
		local found, parent_stack = riftFind(child, id, stack)
		if found then
			return found, parent_stack
		end
	end
end

local function riftStateOf(layout)
	if type(layout) ~= "table" then
		return "bsp"
	end
	local focused = layout.focused_window
	if focused then
		for _, f in ipairs(layout.floating_windows or {}) do
			if f.pid == focused.pid and f.idx == focused.idx then
				return "float"
			end
		end
		local node, in_stack = riftFind(layout.container_tree, focused, false)
		if node and (node.is_fullscreen or node.is_fullscreen_within_gaps) then
			return "zoom"
		end
		if in_stack then
			return "stack"
		end
	end
	local mode = layout.mode or "bsp"
	if mode == "stack" then
		return "stack"
	elseif mode == "floating" then
		return "float"
	end
	return "bsp"
end

function M.attach(palette)
	M.colors = {
		bsp = palette.colors.cyan,
		stack = palette.colors.purple,
		float = palette.colors.yellow,
		zoom = palette.colors.orange,
	}
	M.token = 0
	M.visible = false
	M.last = nil

	M.item = sbar.add("item", "yabai_state", {
		drawing = false,
		width = 0,
		updates = true,
		associated_display = "active",
		padding_left = 6,
		padding_right = 0,
		background = { drawing = false },
		icon = {
			string = ICONS.bsp,
			font = { family = "JetBrainsMono Nerd Font", style = "Regular", size = 13.0 },
			padding_left = 0,
			padding_right = 5,
		},
		label = {
			string = "bsp",
			font = { family = config.font, style = "Semibold", size = 11.0 },
			padding_left = 0,
			padding_right = 4,
		},
	})

	local function animate(props)
		if config.animate then
			sbar.animate("tanh", 15, function()
				M.item:set(props)
			end)
		else
			M.item:set(props)
		end
	end

	local function flash(state)
		M.token = M.token + 1
		local mine = M.token
		local color = M.colors[state]

		M.item:set({
			icon = { string = ICONS[state], color = color },
			label = { string = state, color = color },
		})
		if not M.visible then
			M.visible = true
			M.item:set({ drawing = true, width = 0 })
			animate({ width = "dynamic" })
		end

		sbar.delay(HOLD, function()
			if mine ~= M.token then
				return -- a newer flash took over
			end
			animate({ width = 0 })
			sbar.delay(0.3, function()
				if mine == M.token then
					M.item:set({ drawing = false })
					M.visible = false
				end
			end)
		end)
	end

	local function update(force)
		if config.window_manager == "rift" then
			sbar.exec(execs.rift .. " query layout 2>/dev/null", function(layout)
				local state = riftStateOf(layout)
				if force or state ~= M.last then
					flash(state)
				end
				M.last = state
			end)
			return
		end
		sbar.exec(execs.yabai .. " -m query --spaces --space", function(space)
			sbar.exec(execs.yabai .. " -m query --windows --window 2>/dev/null", function(win)
				local state = stateOf(space, win)
				if force or state ~= M.last then
					flash(state)
				end
				M.last = state
			end)
		end)
	end

	if config.window_manager == "rift" then
		for _, event in ipairs({ "rift_workspace_changed", "rift_focus_changed", "rift_layout_changed" }) do
			sbar.add("event", event)
		end
		M.item:subscribe("rift_workspace_changed", function()
			update(true)
		end)
		M.item:subscribe({ "rift_focus_changed", "rift_layout_changed" }, function()
			update(false)
		end)
	else
		M.item:subscribe("space_change", function()
			update(true)
		end)
		M.item:subscribe("window_focus", function()
			update(false)
		end)
	end

	return M.item
end

return M
