#!/usr/bin/env bash
# Rift version of yabai/pip.sh (skhd: shift + alt - p). Usage: pip.sh [WIDTHxHEIGHT]
#   enter: float the focused window and park it in the bottom right corner
#   leave: put it back the way it was (tiled, or floating where it was)
# Pressing it on a PiP window that was moved or resized snaps it back to the corner.
#
# Not like yabai: rift has no sticky windows, so the PiP stays on its own workspace
# instead of following you to every one. It also can't keep a window above others
# (yabai's --sub-layer above). rift-cli can't move or resize windows, so that part
# goes through the Accessibility API with System Events.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

MARGIN_X=16
MARGIN_Y=15

size=${1:-595x341}
pip_w=${size%x*}
pip_h=${size#*x}

# focused window: id json, pid, floating, frame
read -r id pid floating x y w h < <(rift-cli query workspaces | jq -r '
  .[] | select(.is_active) | .windows[] | select(.is_focused)
  | "\(.id | tojson) \(.id.pid) \(.is_floating) \(.frame.origin.x|round) \(.frame.origin.y|round) \(.frame.size.width|round) \(.frame.size.height|round)"')
[ -n "$id" ] || exit 1
state="${TMPDIR:-/tmp}/rift-pip-$(jq -r '"\(.pid)-\(.idx)"' <<<"$id")"

read -r dx dy dw dh < <(rift-cli query displays | jq -r '
  map(select(.is_active_context))[0].frame
  | "\(.origin.x|round) \(.origin.y|round) \(.size.width|round) \(.size.height|round)"')

# place x y w h: move first, macOS won't grow a window past the edge it sits against
place() {
  osascript - "$pid" "$@" <<'EOF' >/dev/null
on run argv
  set {p, x, y, w, h} to argv
  tell application "System Events" to tell (first process whose unix id is (p as integer))
    set position of window 1 to {x as integer, y as integer}
    delay 0.1
    set size of window 1 to {w as integer, h as integer}
  end tell
end run
EOF
}

frame() {
  rift-cli query workspaces | jq -r --argjson id "$id" '
    .[] | .windows[] | select(.id == $id)
    | "\(.frame.origin.x|round) \(.frame.origin.y|round) \(.frame.size.width|round) \(.frame.size.height|round)"'
}

near() { # near "x y w h" "x y w h": same frame give or take 2px
  local a b i d
  read -ra a <<<"$1"
  read -ra b <<<"$2"
  [ ${#a[@]} -eq 4 ] && [ ${#b[@]} -eq 4 ] || return 1
  for i in 0 1 2 3; do
    d=$((a[i] - b[i]))
    [ "${d#-}" -le 2 ] || return 1
  done
}

original=$(sed -n 1p "$state" 2>/dev/null)
parked=$(sed -n 2p "$state" 2>/dev/null)

if [ -n "$parked" ] && near "$x $y $w $h" "$parked"; then
  # leave PiP
  read -r was_floating ox oy ow oh <<<"$original"
  if [ "$was_floating" = true ]; then
    place "$ox" "$oy" "$ow" "$oh"
  else
    rift-cli execute window toggle-float # back into the tiled layout
  fi
  rm -f "$state"
else
  [ -n "$original" ] || original="$floating $x $y $w $h"
  [ "$floating" = true ] || rift-cli execute window toggle-float
  sleep 0.1
  # start away from the edges, then anchor whatever size the app settles on
  place "$((dx + dw - MARGIN_X - pip_w - 50))" "$((dy + dh - MARGIN_Y - pip_h - 50))" "$pip_w" "$pip_h"
  for _ in 1 2 3 4 5; do
    sleep 0.1
    read -r x y w h < <(frame)
    tx=$((dx + dw - MARGIN_X - w))
    ty=$((dy + dh - MARGIN_Y - h))
    near "$x $y $w $h" "$tx $ty $w $h" && break
    place "$tx" "$ty" "$w" "$h"
  done
  printf '%s\n%s\n' "$original" "$(frame)" >"$state"
fi
