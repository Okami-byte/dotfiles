#!/usr/bin/env bash
# Close a workspace (cmd + alt - w, and right-click in SketchyBar).
# Usage: destroy_workspace.sh [workspace, 0-based; default the active one]
# Its windows move to the workspace before it (the next one if it's the first),
# and you follow them if you were on it. Once empty it drops out of the bar.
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
