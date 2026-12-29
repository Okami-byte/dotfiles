#!/usr/bin/env bash
# Rift version of `yabai -m space --toggle padding; yabai -m space --toggle gap`
# (key: lctrl + alt - g). Rift gaps are global, not per space, so this toggles
# them everywhere. "Off" keeps room at the top for SketchyBar (y = 40 on every
# screen), like yabai's external_bar. The "on" values match config.toml, and a
# config reload also puts them back.
#
# The laptop screen has its own outer gaps in config.toml (per_display.builtin)
# because its usable area starts 38pt down, below the notch strip.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

inner=$(rift-cli execute config get | jq -r '.settings.layout.gaps.inner.horizontal')

builtin() { # builtin <top> <side>: outer gaps for the laptop screen
  rift-cli execute config set settings.layout.gaps.per_display.builtin.outer \
    "{\"top\":$1,\"left\":$2,\"bottom\":$2,\"right\":$2}" >/dev/null
}

if [ "${inner%.*}" -gt 0 ] 2>/dev/null; then
  rift-cli execute config set-outer-gaps 40 0 0 0 >/dev/null
  rift-cli execute config set-inner-gaps 0 0 >/dev/null
  builtin 2 0
else
  rift-cli execute config set-outer-gaps 48 8 8 8 >/dev/null
  rift-cli execute config set-inner-gaps 8 8 >/dev/null
  builtin 10 8
fi
