#!/usr/bin/env bash
# Rift version of yabai's stack cycling (skhd: alt - tab / alt - p).
#   stack_cycle.sh next   ->  yabai -m window --focus stack.next || stack.first
#   stack_cycle.sh prev   ->  yabai -m window --focus stack.prev || stack.last
# Finds the stack holding the focused window in the layout tree and focuses its
# neighbour, wrapping at the ends. Does nothing outside a stack, like yabai.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

step=1
[ "$1" = "prev" ] && step=-1

target=$(rift-cli query layout | jq -r --argjson step "$step" '
  .focused_window as $f
  | select($f != null)
  | [.. | objects
      | select((.layout_kind // "" | ascii_downcase | test("stack")))
      | [.children[] | select(.window_id != null) | .window_id]
      | select(index([$f]) != null)][0]
  | select(. != null and length > 1)
  | .[((index([$f]) + $step) % length + length) % length]
  | tojson')

[ -n "$target" ] && rift-cli execute window focus --window-id "$target"
