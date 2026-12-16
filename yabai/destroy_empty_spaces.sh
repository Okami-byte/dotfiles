#!/usr/bin/env bash
# Destroys empty spaces past the first KEEP once you leave them (yabai space_changed signal).
# "Empty" only counts normal app windows: windows shown on every space (sticky, e.g.
# picture-in-picture) and popup/panel windows (e.g. kitty quick-access) are ignored,
# since yabai otherwise lists them on every space and nothing would ever look empty.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
KEEP=3

busy=$(yabai -m query --windows | jq -c '
  [.[] | select(.subrole == "AXStandardWindow" and (."is-sticky" | not)) | .space] | unique')

yabai -m query --spaces | jq -r --argjson busy "$busy" --argjson keep "$KEEP" '
  .[]
  | select(.index > $keep and (."has-focus" | not) and (."is-native-fullscreen" | not))
  | select(.index as $i | $busy | index($i) | not)
  | .index' |
  sort -rn | xargs -I{} yabai -m space --destroy {}
