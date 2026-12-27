-- Reminders: how many open reminders are overdue or due today.
--
-- Bar:   red count when any is overdue, yellow when some are due today,
--        a dim checklist when there's nothing.
-- Click: popup listing them (overdue first); clicking one opens Reminders.
--
-- helpers/reminders_check.py reads the Reminders databases directly, so the
-- app never has to run.

local popup = require("helpers/popup")

local mod = {}

local MAX_ROWS = 8
local POPUP_WIDTH = 260

-- Setup ----------------------------------------------------------------------
function mod.setup(icons, palette)
	mod.colors = {
		overdue = palette.colors.red,
		today = palette.colors.yellow,
		none = palette.text.muted,
	}

	mod.properties = {
		position = "right",
		update_freq = 60,
		icon = {
			string = icons.reminders,
			font = { family = icons.nerd_font, style = "Regular", size = 14.0 },
			color = mod.colors.none,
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

local function openReminders()
	popup.hide(mod.item)
	sbar.exec("open -a Reminders")
end

local function update(result)
	if type(result) ~= "table" or not result.items then
		return
	end

	local count = result.overdue + result.today
	local color = result.overdue > 0 and mod.colors.overdue or count > 0 and mod.colors.today or mod.colors.none
	mod.item:set({
		icon = { color = color },
		label = { drawing = count > 0, string = tostring(count) },
	})

	for i, row in ipairs(mod.rows) do
		local r = result.items[i]
		if r and i == MAX_ROWS and #result.items > MAX_ROWS then
			row:set({
				drawing = true,
				icon = { color = mod.colors.none },
				label = { string = string.format("+%d more…", #result.items - MAX_ROWS + 1) },
			})
		elseif r then
			row:set({
				drawing = true,
				icon = { color = r.overdue and mod.colors.overdue or mod.colors.today },
				label = { string = r.title .. "  ·  " .. r.when },
			})
		else
			row:set({ drawing = false })
		end
	end
	mod.empty_row:set({ drawing = count == 0 })
end

local function check()
	sbar.exec("./helpers/reminders_check.py", update)
end

-- Load -----------------------------------------------------------------------
function mod.load(icons, palette)
	mod.item = sbar.add("item", mod.properties)
	popup.register(mod.item)

	mod.rows = {}
	for i = 1, MAX_ROWS do
		mod.rows[i] = sbar.add("item", {
			position = "popup." .. mod.item.name,
			drawing = false,
			icon = { string = icons.dot, font = { size = 9.0 }, width = 22, align = "center" },
			label = { width = POPUP_WIDTH - 22, max_chars = 36 },
			background = { color = 0x00000000 },
		})
		mod.rows[i]:subscribe("mouse.clicked", openReminders)
	end
	mod.empty_row = sbar.add("item", {
		position = "popup." .. mod.item.name,
		drawing = false,
		icon = { drawing = false },
		label = { string = "Nothing due today", color = palette.text.muted, width = POPUP_WIDTH },
		background = { color = 0x00000000 },
	})

	mod.item:subscribe({ "routine", "forced", "system_woke" }, check)
	mod.item:subscribe("mouse.clicked", function()
		popup.toggle(mod.item, check)
	end)
	popup.auto_hide(mod.item)

	return mod
end

return mod
