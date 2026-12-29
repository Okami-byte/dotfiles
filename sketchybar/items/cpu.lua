local mod = {}

-- Layout (left to right, right of the notch):
--   top:    "<top process>" label spanning the whole widget
--   bottom: "<load>%" then the load graph
local GRAPH_WIDTH = 100
local PERCENT_WIDTH = 28
local GAP = 2
local WIDGET_WIDTH = PERCENT_WIDTH + GAP + GRAPH_WIDTH

-- Setup
function mod.setup(bar, palette)
	local graph_margin = math.floor(bar.config.height / 8)

	mod.config = {
		graph_margin = graph_margin,
		update_freq = config.cpu_update_freq or 2,
	}

	mod.properties = {
		percent = {
			position = "e",
			drawing = false,

			padding_left = 18,
			padding_right = 0,
			y_offset = -(bar.config.height / 2) + graph_margin + 8,

			label = {
				string = "0%",
				drawing = true,
				align = "left",
				width = PERCENT_WIDTH,
				padding_left = 0,
				padding_right = 0,
				font = { family = config.font, style = "Bold", size = 10.0 },
			},

			icon = { drawing = false },
			background = { drawing = false },
		},

		graph = {
			position = "e",
			drawing = false,
			updates = "on", -- keep graph history while hidden

			padding_left = GAP,
			padding_right = 0,
			y_offset = -(bar.config.height / 2) + graph_margin + 7,

			graph = { color = palette.text.subtle },

			icon = { drawing = false },
			label = { drawing = false },

			background = {
				drawing = true,
				height = bar.config.height - graph_margin * 2 - 9,
			},
		},

		label = {
			position = "e",
			drawing = false,

			-- Pulled back over the percent and graph so the text starts at the widget's left edge
			padding_left = -WIDGET_WIDTH,
			padding_right = 0,
			y_offset = math.floor(bar.config.height / 2) - graph_margin - 5,

			icon = { drawing = false },

			label = {
				string = "CPU",
				drawing = true,
				align = "left",
				width = WIDGET_WIDTH,
				padding_left = 0,
				padding_right = 0,
				color = palette.text.subtle,
				font = { family = config.font, style = "Regular", size = 7.0 },
			},

			background = { drawing = false },
		},
	}

	return mod
end

local function load_color(load, palette)
	if load >= 75 then
		return palette.colors.red
	elseif load >= 50 then
		return palette.colors.orange
	elseif load >= 25 then
		return palette.colors.yellow
	elseif load >= 5 then
		return palette.colors.blue
	end
	return palette.text.subtle
end

-- Load
function mod.load(separator, palette)
	-- Order matters: "e" items are laid out left to right as added
	mod.graph_percent = sbar.add("item", "cpu_percent", mod.properties.percent)
	mod.graph = sbar.add("graph", "cpu_graph", GRAPH_WIDTH, mod.properties.graph)
	mod.graph_label = sbar.add("item", "cpu_label", mod.properties.label)

	mod.visible = false

	-- Toggle visibility from the zone separator's right-click
	function mod.toggle(separator, icons)
		mod.visible = not mod.visible

		if mod.visible then
			mod.graph:set({ drawing = true })
			mod.graph_percent:set({ drawing = true })
			mod.graph_label:set({ drawing = true })
			separator:set({
				icon = {
					string = "􀫰",
					font = { family = config.font, style = "Semibold", size = 14.0 },
					padding_left = 4,
					padding_right = 4,
					y_offset = 0,
				},
			})
		else
			mod.graph:set({ drawing = false })
			mod.graph_percent:set({ drawing = false })
			mod.graph_label:set({ drawing = false })
			separator:set({ icon = icons.zones.collapsed })
		end
	end

	-- cpu_load reads CPU ticks from the kernel and fires cpu_update, so
	-- nothing is spawned per tick. killall clears a copy left by a reload.
	sbar.exec(
		"killall cpu_load >/dev/null 2>&1; exec ./helpers/event_providers/cpu_load/bin/cpu_load cpu_update "
			.. mod.config.update_freq
	)

	local top_process = "ps -Aceo pid,pcpu,comm -r | awk 'NR==2{printf \"%s%% - %s [%s]\", $2, $3, $1}'"
	-- Whole-system power from macmon (sudoless); one 500ms sample fits inside a cpu_update tick
	if execs.macmon then
		top_process = top_process
			.. "; "
			.. execs.macmon
			.. [[ pipe -s 1 -i 500 | sed -nE 's/.*"sys_power":([0-9.]+).*/\1/p' | xargs printf ' | %.2fW']]
	end

	mod.graph:subscribe("cpu_update", function(env)
		local load = tonumber(env.total_load)
		local color = load_color(load, palette)

		mod.graph:push({ load / 100 })
		mod.graph:set({ graph = { color = color } })
		mod.graph_percent:set({ label = { string = load .. "%" } })

		-- Only pay for the top-process lookup while the widget is shown.
		if mod.visible then
			sbar.exec(top_process, function(proc)
				mod.graph_label:set({ label = { string = proc, color = color } })
			end)
		end
	end)

	return mod
end

return mod
