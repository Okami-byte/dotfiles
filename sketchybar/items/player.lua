local mod = {}

-- Setup
function mod.setup(bar, icons, palette)
	mod.config = {
		artw_height = bar.config.height - 8,
		info_width = 80,
		title_margin = bar.config.height / 3.2,
	}

	mod.properties = {
		artwork = {
			position = "q",

			drawing = false,
			padding_left = 0,
			padding_right = 22,

			updates = true,

			icon = {
				padding_right = 0,
				padding_left = 0,
				color = palette.text.muted,
				align = "center",
			},

			label = { drawing = false },

			background = {
				drawing = true,
				image = {
					border_width = 1,
					corner_radius = 4,
					border_color = palette.bar.border,
				},
			},
		},
		title = {
			position = "q",

			drawing = false,

			y_offset = (bar.config.height / 2) - mod.config.title_margin,
			padding_left = -mod.config.info_width,
			padding_right = 0,

			icon = { drawing = false },

			label = {
				max_chars = mod.config.info_width / 5.5,
				align = "right",
				width = mod.config.info_width,
				font = { size = 10.0, style = "Semibold" },
			},

			background = { height = 8 },
		},
		subtitle = {
			position = "q",

			drawing = false,

			y_offset = -(bar.config.height / 2) + mod.config.title_margin,
			padding_left = 0,
			padding_right = 0,

			icon = { drawing = false },

			label = {
				color = palette.text.subtle,
				max_chars = mod.config.info_width / 5.5,
				align = "right",
				width = mod.config.info_width,
				font = { size = 9.0, style = "Semibold" },
			},

			background = { height = 8 },
		},
	}

	mod.event_name = "media_update"

	mod.state = {
		last_pid = nil,
		play_refc = 0,
		last_play = nil,
	}

	return mod
end

local function loadStream(event_name)
	sbar.exec([[
    #SKETCHYBAR_MEDIA_STREAM#

    lastpid=$(cat ${TMPDIR}/sketchybar/pids 2> /dev/null || echo 0);

    if ps -p $lastpid -o command= | grep '#SKETCHYBAR_MEDIA_STREAM#' > /dev/null; then 
      #echo Killing PIDs: "$(pgrep -P $lastpid)" "$lastpid" >&2
      kill -9 $(pgrep -P $lastpid) $lastpid
    fi;

    mkdir -p ${TMPDIR}/sketchybar;

    (
    ]] .. execs.media_control .. [[ stream | \
    while IFS= read -r line; do 
      sketchybar --trigger ]] .. event_name .. [[ "INFO=$line"
    done
    ) > /dev/null 2>&1 &
    echo $! > ${TMPDIR}/sketchybar/pids;
	]], function(result, exit_code)
		log("media-stream", "Exited with code: " .. exit_code)
	end)
end

local art_version = 0

local function mediaDecode(artwork, title, subtitle, separator, icons)
	return function(env)
		if env.INFO.payload and next(env.INFO.payload) then
			separator.addRef("media")

			if env.INFO.payload.processIdentifier then
				mod.state.last_pid = env.INFO.payload.processIdentifier
			end

			if env.INFO.payload.playing ~= nil and env.INFO.diff then
				mod.state.last_play = env.INFO.payload.playing
				mod.state.play_refc = mod.state.play_refc + 1

				artwork:set({ icon = { string = env.INFO.payload.playing and icons.player.pause or icons.player.play } })

				local refc_at_trigger = mod.state.play_refc
				sbar.delay(5, function()
					if mod.state.play_refc == refc_at_trigger then
						artwork:set({ icon = { string = "" } })
					end
				end)
			end

			if env.INFO.payload.title then
				title:set({ drawing = true })
				title:set({ label = env.INFO.payload.title })
			end

			if env.INFO.payload.artist then
				subtitle:set({ drawing = true })
				subtitle:set({
					label = env.INFO.payload.artist
						.. (
							(env.INFO.payload.album and env.INFO.payload.album ~= "")
								and (" - " .. env.INFO.payload.album)
							or ""
						),
				})
			end

			if env.INFO.payload.artworkData then
				artwork:set({ drawing = true })
				art_version = art_version + 1
				local this_version = art_version
				sbar.exec([[
          #mkdir -p ${TMPDIR}/sketchybar
          tmp_file=$(mktemp ${TMPDIR}/sketchybar/cover.XXXXXXXXXX)

          echo "]] .. env.INFO.payload.artworkData .. [[" | base64 -d >$tmp_file

          type=$(]] .. execs.identify .. [[ -ping -format '%m' $tmp_file)

          case $type in
          "JPEG")
			  	  ext=jpg
			  	  ;;
			    "PNG")
			  	  ext=png
			  	  ;;
          *)
            ext=jpeg
            ]] .. execs.magick .. [[ $tmp_file jpeg:$tmp_file
          esac

          size=$(]] .. execs.identify .. [[ -ping -format '%h,%w' $tmp_file)

			    mv $tmp_file $tmp_file.$ext

          printf "%s,%s" "$tmp_file.$ext" $size
          ]], function(result, exit_code)
					if art_version ~= this_version then
						return
					end
					local path, height, width = table.unpack(strSplit(result, ","))
					local scale = mod.config.artw_height / height

					artwork:set({
						icon = { width = width * scale },
						background = { image = { string = path, scale = scale } },
					})

					sbar.exec('sleep 0.5; rm -rf "' .. path .. '"')
				end)
			end
		elseif mod.state.last_pid then
			sbar.exec("ps -p " .. mod.state.last_pid, function(result, exit_code)
				if exit_code > 0 then
					separator.dropRef("media")
					artwork:set({ drawing = false })
					title:set({ drawing = false })
					subtitle:set({ drawing = false })
				end
			end)
		end
	end
end

local function hoverToggle(items)
	return function(env)
		local hovering = (env.SENDER == "mouse.entered")
		for _, v in pairs(items) do
			v:set({ scroll_texts = hovering })
		end
		-- sketchybar only starts a scroll every 15th tick of an item's counter, and
		-- hover resets it only for the item under the mouse. Both lines share one
		-- hover box, so fire an event that resets both counters.
		if hovering then
			sbar.trigger("player_hover")
		end
	end
end

-- Load
function mod.load(separator, icons)
	mod.artwork = sbar.add("item", mod.properties.artwork)
	mod.title = sbar.add("item", mod.properties.title)
	mod.subtitle = sbar.add("item", mod.properties.subtitle)

	sbar.add("event", mod.event_name)
	mod.artwork:subscribe(mod.event_name, mediaDecode(mod.artwork, mod.title, mod.subtitle, separator, icons))

	mod.artwork:subscribe("mouse.clicked", function(env)
		sbar.exec(execs.media_control .. " toggle-play-pause")
	end)

	local display_player = function(env)
		sbar.exec(execs.menubar .. ' -s "' .. menu_items.media_player .. '"')
	end

	mod.title:subscribe("mouse.clicked", display_player)
	mod.subtitle:subscribe("mouse.clicked", display_player)

	sbar.add("event", "player_hover")
	mod.title:subscribe("player_hover", function() end)
	mod.subtitle:subscribe("player_hover", function() end)

	mod.title:subscribe({ "mouse.entered", "mouse.exited" }, hoverToggle({ mod.title, mod.subtitle }))
	mod.subtitle:subscribe({ "mouse.entered", "mouse.exited" }, hoverToggle({ mod.title, mod.subtitle }))

	loadStream(mod.event_name)

	return mod
end

return mod
