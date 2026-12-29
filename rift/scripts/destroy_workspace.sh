#!/usr/bin/env bash
# Rift version of `yabai -m space --destroy` (key: cmd + alt - w, and right-click
# on a workspace in SketchyBar). Usage: destroy_workspace.sh [workspace, 0-based]
#
# Rift keeps a fixed set of workspaces, so nothing is deleted. Like yabai, the
# windows move to the workspace before it (the next one when it's the first) and
# you land there if you were on it. The emptied workspace drops out of the bar
# (past the first three), which is what a destroyed space looks like.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

workspaces=$(rift-cli query workspaces)
active=$(jq '.[] | select(.is_active) | .index' <<<"$workspaces")
target=${1:-$active}
dest=$((target > 0 ? target - 1 : 1))

jq -r --argjson t "$target" '.[] | select(.index == $t) | .windows[].id.idx' <<<"$workspaces" |
  while read -r idx; do
    rift-cli execute workspace move-window "$dest" "$idx" >/dev/null
  done

[ "$target" = "$active" ] && rift-cli execute workspace switch "$dest" >/dev/null
exit 0
