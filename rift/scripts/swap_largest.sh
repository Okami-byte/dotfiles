#!/usr/bin/env bash
# Rift version of `yabai -m window --swap largest` (skhd: shift + alt - return).
# Swaps the focused window with the biggest tiled window on the active workspace.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

ids=$(rift-cli query workspaces | jq -r '
  (.[] | select(.is_active)) as $ws
  | [$ws.windows[] | select(.is_floating | not)] as $tiled
  | ($tiled[] | select(.is_focused) | .id | tojson) as $focused
  | ($tiled | max_by(.frame.size.width * .frame.size.height) | .id | tojson) as $largest
  | select($focused != $largest)
  | "\($focused)\t\($largest)"')

[ -n "$ids" ] || exit 0
IFS=$'\t' read -r focused largest <<<"$ids"
rift-cli execute layout swap-windows "$focused" "$largest"
