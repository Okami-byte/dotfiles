#!/usr/bin/env bash
# New workspace (cmd + alt - n, and the "+" in SketchyBar).
# Jumps to the first unused workspace after the last one shown in the bar, so it
# appears at the end; creates one if all are in use.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
KEEP=3 # workspaces always shown; keep in sync with RIFT_KEEP in sketchybar/items/spaces.lua

index=$(rift-cli query workspaces | jq -r --argjson keep "$KEEP" '
  ([.[] | select(.window_count > 0 or .is_active or .index < $keep) | .index] | max) as $last
  | ([.[] | select(.index > $last and .window_count == 0) | .index] | min)
    // ([.[] | select(.index >= $keep and .window_count == 0 and (.is_active | not)) | .index] | min)
    // empty')

if [ -n "$index" ]; then
  rift-cli execute workspace switch "$index"
else
  # all in use
  rift-cli execute workspace create
fi
