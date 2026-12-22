local mod = {}

local GRAPH_WIDTH = 75
local PERCENT_WIDTH = 24
local ICON_WIDTH = 18

-- Setup
function mod.setup(bar, palette)
	local graph_margin = math.floor(bar.config.height / 8)

	mod.config = {
		graph_margin = graph_margin,
		update_freq = config.cpu_update_freq or 2,
	}

	mod.properties = {
		graph = {
			position = "e",
			drawing = false,
			updates = "on", -- keep graph history while hidden

			padding_left = 0,
			padding_right = -45,
			y_offset = -(bar.config.height / 2) + graph_margin + 7,

			graph = { color = palette.text.subtle },

			icon = { drawing = false },
			label = { drawing = false },

			background = {
				drawing = true,
				padding_left = 4,
				padding_right = 0,
				height = bar.config.height - graph_margin * 2 - 9,
			},
		},

		percent = {
			position = "e",
			drawing = false,

			padding_left = 6,
			padding_right = 0,
			y_offset = -(bar.config.height / 2) + graph_margin + 8,

			-- icon = {
			-- 	string = "",
			-- 	drawing = true,
			-- 	color = palette.text.subtle,
			-- 	width = ICON_WIDTH,
			-- 	padding_left = 0,
			-- 	padding_right = 0,
			-- 	font = { family = config.font, style = "Regular", size = 10.0 },
			-- },

			label = {
				string = "0%",
				drawing = true,
				width = PERCENT_WIDTH,
				padding_left = 0,
				padding_right = 0,
				font = { family = config.font, style = "Bold", size = 10.0 },
			},

			background = { drawing = false },
		},

		label = {
			position = "e",
			drawing = false,

			-- Negative paddings pull the item back to overlap the graph+percent area.
			-- Account for icon width so the top text aligns with the widget's left edge.
			padding_left = -(PERCENT_WIDTH + ICON_WIDTH),
			padding_right = -GRAPH_WIDTH,
			y_offset = math.floor(bar.config.height / 2) - graph_margin - 5,

			icon = { drawing = false },

			label = {
				string = "CPU",
				drawing = true,
				width = GRAPH_WIDTH + PERCENT_WIDTH + ICON_WIDTH,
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
	mod.graph = sbar.add("graph", "cpu_graph", GRAPH_WIDTH, mod.properties.graph)
	mod.graph_percent = sbar.add("item", "cpu_percent", mod.properties.percent)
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
