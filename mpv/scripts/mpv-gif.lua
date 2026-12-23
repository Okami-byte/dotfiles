-- Original by Ruin0x11
-- Ported to Windows by Scheliux, Dragoner7
-- Ported to macOS/Unix (subprocess args instead of a shell, real temp
-- paths, ~ expansion, ffmpeg lookup outside $PATH) for this config.

-- Create animated GIFs with mpv
-- Requires ffmpeg. Burning in subtitles also needs an ffmpeg built with
-- libass (Homebrew: `brew install ffmpeg-full`).
-- Adapted from http://blog.pkh.me/p/21-high-quality-gif-with-ffmpeg.html
-- Usage: "b" to set start frame, "B" to set end frame, "Ctrl+b" to create.

require 'mp.options'
local msg = require 'mp.msg'
local utils = require 'mp.utils'

local options = {
    dir = "~/Movies/mpv-gifs",
    rez = 600,
    fps = 15,
    -- Leave empty to search the usual Homebrew/MacPorts locations, then $PATH.
    ffmpeg_path = "",
}

read_options(options, "gif")


local fps

-- Check for invalid fps values
if options.fps ~= nil and options.fps >= 1 and options.fps < 30 then
    fps = options.fps
else
    fps = 15
end

-- Set this to the filters to pass into ffmpeg's -vf option.
-- filters="fps=24,scale=320:-1:flags=spline"
local filters = string.format("fps=%s,scale='trunc(ih*dar/2)*2:trunc(ih/2)*2',setsar=1/1,scale=%s:-1:flags=spline", fps, options.rez) --change spline to lanczos depending on preference

local start_time = -1
local end_time = -1
local busy = false

local function file_exists(name)
    local f = io.open(name, "r")
    if f ~= nil then io.close(f) return true else return false end
end

local function expand(path)
    return mp.command_native({"expand-path", (string.gsub(path, '"', ''))})
end

-- mpv launched from Finder or an app bundle does not inherit the shell's
-- $PATH, so look in the usual places before falling back to plain "ffmpeg".
-- ffmpeg-full comes first because Homebrew's plain ffmpeg has no libass.
local ffmpeg
local function find_ffmpeg()
    if ffmpeg then return ffmpeg end
    if options.ffmpeg_path ~= "" then
        ffmpeg = expand(options.ffmpeg_path)
        return ffmpeg
    end
    for _, candidate in ipairs({
        "/opt/homebrew/opt/ffmpeg-full/bin/ffmpeg",
        "/usr/local/opt/ffmpeg-full/bin/ffmpeg",
        "/opt/homebrew/bin/ffmpeg",
        "/usr/local/bin/ffmpeg",
        "/opt/local/bin/ffmpeg",
    }) do
        if file_exists(candidate) then
            ffmpeg = candidate
            return ffmpeg
        end
    end
    ffmpeg = "ffmpeg"
    return ffmpeg
end

local function run(args)
    return mp.command_native({
        name = "subprocess",
        args = args,
        playback_only = false,
        capture_stdout = true,
        capture_stderr = true,
    })
end

local has_subtitles_filter
local function ffmpeg_has_libass()
    if has_subtitles_filter == nil then
        local res = run({find_ffmpeg(), "-hide_banner", "-filters"})
        has_subtitles_filter = res.status == 0 and res.stdout:find("%ssubtitles%s") ~= nil
    end
    return has_subtitles_filter
end

-- Escape a value for an ffmpeg filter option, then for the filtergraph.
-- https://ffmpeg.org/ffmpeg-filters.html#Notes-on-filtergraph-escaping
local function esc_filter_value(s)
    s = s:gsub("[\\':]", "\\%0")
    s = s:gsub("[\\'%[%],;]", "\\%0")
    return s
end

local function temp_dir()
    local tmp = os.getenv("TMPDIR") or "/tmp"
    return (tmp:gsub("/+$", ""))
end

local function selected_sub_index()
    -- ffmpeg's "si" counts subtitle streams only, in file order.
    local index = 0
    for _, track in ipairs(mp.get_property_native("track-list", {})) do
        if track.type == "sub" and not track.external then
            if track.selected then return index end
            index = index + 1
        end
    end
    return nil
end

local function make_gif_internal(burn_subtitles)
    if busy then
        mp.osd_message("Already creating a GIF.")
        return
    end

    local start_time_l = start_time
    local end_time_l = end_time
    if start_time_l == -1 or end_time_l == -1 or start_time_l >= end_time_l then
        mp.osd_message("Invalid start/end time.")
        return
    end

    local pathname = mp.get_property("path", "")
    -- Relative paths are resolved against mpv's working dir, not ffmpeg's.
    if not pathname:find("^%a[%w+.-]*://") then
        pathname = utils.join_path(mp.get_property("working-directory", ""), pathname)
    end

    local trim_filters = filters
    local copyts = {}

    if burn_subtitles then
        local si = selected_sub_index()
        if si == nil then
            mp.osd_message("No embedded subtitle track selected.")
            return
        end
        if not ffmpeg_has_libass() then
            mp.osd_message("This ffmpeg has no libass (subtitles filter).\nbrew install ffmpeg-full", 5)
            return
        end
        trim_filters = trim_filters .. string.format(",subtitles=filename=%s:si=%d", esc_filter_value(pathname), si)
        copyts = {"-copyts"}
    end

    local output_directory = expand(options.dir)
    local mk = run({"mkdir", "-p", output_directory})
    if mk.status ~= 0 then
        mp.osd_message("Can't create GIF folder: " .. output_directory)
        return
    end

    -- pick an unused output name
    local filename = mp.get_property("filename/no-ext", "mpv")
    local file_path = utils.join_path(output_directory, filename)
    local gifname
    for i = 0, 999 do
        local fn = string.format('%s_%03d.gif', file_path, i)
        if not file_exists(fn) then
            gifname = fn
            break
        end
    end
    if not gifname then
        mp.osd_message('No available filenames!')
        return
    end

    local palette = utils.join_path(temp_dir(), string.format("mpv-gif-palette-%d.png", mp.get_property_number("pid", 0)))
    local position = tostring(start_time_l)
    local duration = tostring(end_time_l - start_time_l)

    local palette_args = {find_ffmpeg(), "-v", "warning", "-ss", position, "-t", duration, "-i", pathname,
        "-vf", trim_filters .. ",palettegen", "-y", palette}

    local gif_args = {find_ffmpeg(), "-v", "warning", "-ss", position}
    for _, a in ipairs(copyts) do gif_args[#gif_args + 1] = a end
    for _, a in ipairs({"-t", duration, "-i", pathname, "-i", palette,
        "-lavfi", trim_filters .. " [x]; [x][1:v] paletteuse", "-y", gifname}) do
        gif_args[#gif_args + 1] = a
    end

    local function fail(step, res)
        busy = false
        os.remove(palette)
        local err = (res and (res.stderr ~= "" and res.stderr or res.error_string)) or "unknown error"
        msg.error("GIF " .. step .. " failed: " .. err)
        mp.osd_message("Error creating GIF, check the console (`) for details.")
    end

    busy = true
    mp.osd_message("Creating GIF…")
    msg.debug(utils.to_string(palette_args))

    -- run both ffmpeg passes off the main thread so playback keeps going
    mp.command_native_async({name = "subprocess", args = palette_args, playback_only = false, capture_stderr = true},
        function(ok, res)
            if not ok or res.status ~= 0 then return fail("palette", res) end
            msg.debug(utils.to_string(gif_args))
            mp.command_native_async({name = "subprocess", args = gif_args, playback_only = false, capture_stderr = true},
                function(ok2, res2)
                    os.remove(palette)
                    busy = false
                    if not ok2 or res2.status ~= 0 or not file_exists(gifname) then
                        return fail("encode", res2)
                    end
                    msg.info("GIF created: " .. gifname)
                    mp.osd_message("GIF created: " .. gifname)
                end)
        end)
end

local function make_gif_with_subtitles()
    make_gif_internal(true)
end

local function make_gif()
    make_gif_internal(false)
end

local function set_gif_start()
    start_time = mp.get_property_number("time-pos", -1)
    mp.osd_message("GIF Start: " .. start_time)
end

local function set_gif_end()
    end_time = mp.get_property_number("time-pos", -1)
    mp.osd_message("GIF End: " .. end_time)
end

-- all keybindings here are set to nil on purpose 'cause I modified the keybindings (in input.conf)
mp.add_key_binding(nil, "set_gif_start", set_gif_start)
mp.add_key_binding(nil, "set_gif_end", set_gif_end)
mp.add_key_binding(nil, "make_gif", make_gif)
mp.add_key_binding(nil, "make_gif_with_subtitles", make_gif_with_subtitles)
