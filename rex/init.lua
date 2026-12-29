--
-- ██████╗ ███████╗██╗  ██╗
-- ██╔══██╗██╔════╝╚██╗██╔╝
-- ██████╔╝█████╗   ╚███╔╝
-- ██╔══██╗██╔══╝   ██╔██╗
-- ██║  ██║███████╗██╔╝ ██╗
-- ╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝
--
-- Port of ~/.config/tmux/tmux.conf + tmux.reset.conf
-- https://www.superlogical.com/rex/docs/customize/config.md
--
-- Rex terms: tmux session = session, tmux window = tab, tmux pane = pane.
-- Reload with `prefix r` or `rex config reload`.

local leader = "ctrl+a"

local home = os.getenv("HOME")
local sesh = "/opt/homebrew/bin/sesh"
local rex_dir = home
	.. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS"
local scripts = home .. "/.config/rex/scripts"

-- ── Helpers ───────────────────────────────────────────────────────────

-- Directory of the focused pane (like tmux's #{pane_current_path}).
-- The terminal reports it as a file:// URL.
local function pane_cwd()
	local r = rex.block.call("com.superlogical.terminal", "pwd", {})
	if r == nil or r.pwd == nil then
		return home
	end
	local path = r.pwd:gsub("^file://[^/]*", "")
	return (path:gsub("%%(%x%x)", function(hex)
		return string.char(tonumber(hex, 16))
	end))
end

-- Centered floating pane covering `size` of the window
-- (like tmux's display-popup -w/-h).
local function popup(command, size, cwd)
	local margin = (1 - size) / 2
	local ok, err = rex.session.new_layer({
		bounds = { margin, margin, size, size },
		focus = true,
		layout = rex.layout.block({
			flavor = "com.superlogical.terminal.shell",
			options = { command = command, cwd = cwd },
		}),
	})
	if ok == nil then
		error(err, 0)
	end
end

-- Define an action that opens `command` in a popup at the pane's directory.
local function popup_action(name, title, command, size)
	rex.action({
		name = name,
		title = title,
		category = "Popups",
		run = function()
			popup(command, size, pane_cwd())
		end,
	})
end

-- Run sesh in the background (no popup) and return its output.
-- rex.exec starts with a bare environment, so PATH must reach the rex CLI.
local function run_sesh(ctx, args)
	local r = rex.exec({ sesh, unpack(args) }, {
		env = {
			HOME = home,
			PATH = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:" .. rex_dir,
			REX_BLOCK = ctx.block_id or "rex",
			SESH_REX_CLIENT = ctx.client_id or "",
		},
		timeout = 10,
	})
	if r == nil or not r.ok then
		error(r and r.stderr or ("sesh " .. args[1] .. " failed"), 0)
	end
	return r.stdout
end

-- Open sesh in a popup. SESH_REX_CLIENT tells sesh which Rex app to switch.
local function sesh_popup(ctx, args, size)
	popup({ "env", "SESH_REX_CLIENT=" .. (ctx.client_id or ""), sesh, unpack(args) }, size)
end

-- ── Session & Client ──────────────────────────────────────────────────

rex.bind(leader .. ">shift+q", "session.close") -- kill-session
rex.bind(leader .. ">shift+;", "client.palette.toggle") -- command-prompt
rex.bind(leader .. ">r", "client.config.reload") -- source-file
rex.bind(leader .. ">b", "client.sidebar.toggle") -- Rex only: show/hide the sidebar

-- ── Tabs (tmux windows) ───────────────────────────────────────────────

rex.action({
	name = "tab_new_home",
	title = "New Tab in Home",
	category = "Tabs",
	run = function()
		rex.session.new_window({
			layout = rex.layout.block({
				flavor = "com.superlogical.terminal.shell",
				options = { cwd = home },
			}),
		})
	end,
})

rex.bind(leader .. ">ctrl+c", "client.tab.new") -- new-window (built-in, app follows the new tab)
rex.bind(leader .. ">ctrl+a", "client.navigate.back") -- last-window
rex.bind(leader .. ">p", "client.tab.previous") -- previous-window
rex.bind(leader .. ">n", "client.tab.next") -- next-window
rex.bind(leader .. ">,", "client.tab.rename") -- rename-window

-- ── Panes ─────────────────────────────────────────────────────────────

rex.bind(leader .. ">-", "pane.split", { direction = "down" }) -- split-window -v
rex.bind(leader .. ">\\", "pane.split", { direction = "right" }) -- split-window -h

rex.bind(leader .. ">h", "pane.focus", { direction = "left" })
rex.bind(leader .. ">j", "pane.focus", { direction = "down" })
rex.bind(leader .. ">k", "pane.focus", { direction = "up" })
rex.bind(leader .. ">l", "pane.focus", { direction = "right" })

rex.bind(leader .. ">z", "pane.zoom") -- resize-pane -Z
rex.bind(leader .. ">shift+x", "pane.close") -- kill-pane
rex.bind(leader .. ">m", "pane.minimize_floating") -- Rex only: tuck a popup into the corner

rex.bind(leader .. ">shift+9", "pane.resize", { direction = "left", amount = 20 }) -- (
rex.bind(leader .. ">shift+0", "pane.resize", { direction = "right", amount = 20 }) -- )
rex.bind(leader .. ">shift+-", "pane.resize", { direction = "down", amount = 7 }) -- _
rex.bind(leader .. ">shift+=", "pane.resize", { direction = "up", amount = 7 }) -- +

-- ── Copy Mode ─────────────────────────────────────────────────────────

rex.bind(leader .. ">escape", "pane.copy_mode.enter") -- copy-mode

-- ── Popups ────────────────────────────────────────────────────────────

popup_action("popup_yazi", "Open Yazi", { "yazi" }, 0.7)
popup_action("popup_shell", "Open Shell", { "fish" }, 0.7)
popup_action("popup_lazygit", "Open Lazygit", { "lazygit" }, 0.9)
popup_action("popup_btop", "Open btop", { "btop" }, 0.9)
popup_action("popup_spotatui", "Open spotatui", { "spotatui" }, 0.8)

rex.bind(leader .. ">ctrl+y", "popup_yazi")
rex.bind(leader .. ">ctrl+t", "popup_shell")
rex.bind(leader .. ">ctrl+g", "popup_lazygit")
rex.bind(leader .. ">ctrl+b", "popup_btop")
rex.bind(leader .. ">s", "popup_spotatui") -- minimize with prefix m to keep it playing

-- ── Sesh ──────────────────────────────────────────────────────────────
-- Switching sessions needs Remote Control on (Settings → General).

rex.action({
	name = "sesh_pick",
	title = "Sesh Picker",
	category = "Sessions",
	run = function(ctx)
		sesh_popup(ctx, { "picker", "-Hds" }, 1)
	end,
})

rex.action({
	name = "sesh_pick_tagged",
	title = "Sesh Picker (# query)",
	category = "Sessions",
	run = function(ctx)
		sesh_popup(ctx, { "picker", "-idHs", "--query", "#" }, 1)
	end,
})

rex.action({
	name = "sesh_worktree",
	title = "Sesh Worktree Picker",
	category = "Sessions",
	run = function(ctx)
		sesh_popup(ctx, { "worktree", "picker" }, 1)
	end,
})

rex.action({
	name = "sesh_windows",
	title = "Sesh Window Picker",
	category = "Sessions",
	run = function(ctx)
		-- SESH_REX_CLIENT tells the script which Rex app to move to the chosen tab.
		popup({ "env", "SESH_REX_CLIENT=" .. (ctx.client_id or ""), scripts .. "/sesh_window_picker.sh" }, 1)
	end,
})

rex.action({
	name = "sesh_url",
	title = "Sesh Open URLs",
	category = "Sessions",
	run = function(ctx)
		if run_sesh(ctx, { "url", "--list", "--history", "2000" }):match("^%s*$") then
			error("No URLs in this pane", 0)
		end
		-- sesh url reads the focused pane, so open the popup without focus, let
		-- sesh read this pane, then move focus into the popup for the picker.
		local ok, err = rex.session.new_layer({
			bounds = { 0.1, 0.1, 0.8, 0.8 },
			focus = false,
			layout = rex.layout.block({
				flavor = "com.superlogical.terminal.shell",
				options = {
					command = { "env", "SESH_REX_CLIENT=" .. (ctx.client_id or ""), sesh, "url", "--history", "2000" },
				},
			}),
		})
		if ok == nil then
			error(err, 0)
		end
		rex.exec({ "/bin/sleep", "0.4" }, { timeout = 2 }) -- rex.sleep/after aren't in actions
		rex.call("session.focus_block", { session_id = ctx.session_id, block_id = ok.block_ids[1] })
	end,
})

rex.action({
	name = "sesh_last",
	title = "Sesh Last Session",
	category = "Sessions",
	run = function(ctx)
		run_sesh(ctx, { "last" })
	end,
})

rex.bind(leader .. ">;", "sesh_pick")
rex.bind(leader .. ">shift+1", "sesh_pick_tagged") -- !
rex.bind(leader .. ">w", "sesh_worktree")
rex.bind(leader .. ">shift+w", "sesh_windows")
rex.bind(leader .. ">u", "sesh_url")
rex.bind(leader .. ">shift+l", "sesh_last")

-- ── Where am I ────────────────────────────────────────────────────────
-- Flash the session name in a tiny box in the bottom-left corner for a moment.
-- The name is printed in the body; with pane headers on hover, nothing else shows.

-- Find the rect [x, y, w, h] of block `id` in a layout tree.
local function block_rect(node, id)
	if node == nil then
		return nil
	end
	if node.block_id == id then
		return node.rect
	end
	if node.split then
		return block_rect(node.split.before, id) or block_rect(node.split.after, id)
	end
end

rex.action({
	name = "whereami",
	title = "Where Am I",
	category = "Sessions",
	run = function(ctx)
		-- rex.session_id is only set in scripts; actions get it from ctx.
		local view, verr = rex.call("session.view", { session_id = ctx.session_id })
		if view == nil then
			error(verr or "can't read the session", 0)
		end
		local label = view.label or "?"

		-- Window size in cells = focused pane's size / its share of the window.
		local cols, rows = 300, 80
		for _, win in ipairs(view.windows or {}) do
			if win.window_id == view.active_window_id then
				-- An unnamed tab's label is "Window <id suffix>"; show the pane's
				-- title instead, as the tab bar does.
				local tab = win.label
				if tab == nil or tab:match("^Window %x+$") then
					local t = rex.block.call("com.superlogical.terminal", "title", {})
					tab = t and ((t.title ~= "" and t.title) or (t.owner and t.owner.name)) or nil
				end
				if tab and tab ~= "" then
					label = label .. " | " .. tab
				end
				local id = ctx.block_id or win.focused_block_id
				for _, layer in ipairs(win.layers or {}) do
					local rect = block_rect(layer.layout, id)
					local size = rect and rex.block.call("com.superlogical.terminal", "size", {})
					if size and size.columns then
						cols, rows = size.columns / rect[3], size.rows / rect[4]
						break
					end
				end
			end
		end

		-- One row of text plus the frame's padding.
		local w = math.min((#label + 3) / cols, 0.5)
		local h = math.min(1.5 / rows, 0.2)
		local ok, err = rex.session.new_layer({
			bounds = { 0.005, 1 - h - 0.005, w, h },
			focus = false,
			layout = rex.layout.block({
				flavor = "com.superlogical.terminal.shell",
				label = label,
				options = { command = { "sh", "-c", 'printf "\\033[?25l%s" "$1"; sleep 1', "sh", label } },
			}),
		})
		if ok == nil then
			error(err, 0)
		end
	end,
})

rex.bind(leader .. ">i", "whereami")

-- ── Shell history ─────────────────────────────────────────────────────

dofile(home .. "/.config/rex/history.lua") -- prefix ctrl+h
