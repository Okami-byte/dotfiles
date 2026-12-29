#!/usr/bin/env bash
# Rift version of `yabai -m space --create && yabai -m space --focus last`
# (skhd: cmd + alt - n, and the "+" after the workspaces in SketchyBar).
#
# Rift keeps a fixed set of workspaces (config.toml: default_workspace_count), and
# SketchyBar only shows 1-3 plus any that hold windows. "Creating" one means
# jumping to the first unused workspace after the last one shown, so it appears
# at the end of the bar the way a new yabai space does.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
KEEP=3 # keep in sync with yabai/destroy_empty_spaces.sh and the bar

index=$(rift-cli query workspaces | jq -r --argjson keep "$KEEP" '
  ([.[] | select(.window_count > 0 or .is_active or .index < $keep) | .index] | max) as $last
  | ([.[] | select(.index > $last and .window_count == 0) | .index] | min)
    // ([.[] | select(.index >= $keep and .window_count == 0 and (.is_active | not)) | .index] | min)
    // empty')

if [ -n "$index" ]; then
  rift-cli execute workspace switch "$index"
else
  # All nine are in use: let rift add another
  rift-cli execute workspace create
fi
