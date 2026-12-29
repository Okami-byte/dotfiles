#!/usr/bin/env bash
# Rift version of `yabai -m space --toggle padding; yabai -m space --toggle gap`
# (skhd: lctrl + alt - g). Rift gaps are global, not per space, so this toggles
# them everywhere. "Off" keeps 40 at the top for SketchyBar, like yabai's external_bar.
# The "on" values match config.toml, and a config reload also puts them back.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

inner=$(rift-cli execute config get | jq -r '.. | objects | select(has("inner")) | .inner.horizontal' | head -1)

if [ "${inner%.*}" -gt 0 ] 2>/dev/null; then
  rift-cli execute config set-outer-gaps 40 0 0 0
  rift-cli execute config set-inner-gaps 0 0
else
  rift-cli execute config set-outer-gaps 48 8 8 8
  rift-cli execute config set-inner-gaps 8 8
fi
