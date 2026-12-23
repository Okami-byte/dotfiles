#!/usr/bin/env bash
# Picture-in-picture toggle for the focused window.
# Usage: pip.sh [WIDTHxHEIGHT] [window id]   (the size is set in skhdrc)
#   enter: float, shrink into the bottom right corner, show on every space, keep on top
#   leave: undo all of that and put the window back where it was
# Pressing it on a PiP window that was moved or resized snaps it back to the corner.
#
# yabai only has *toggles* for float and sticky, so check the current state before each
# one. Toggling blindly tiled apps that already float (manage=off, e.g. mpv), which made
# the resize fail and left sticky out of step.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# Gap to the right and bottom screen edges.
MARGIN_X=16
MARGIN_Y=15

size=${1:-595x341}
pip_w=${size%x*}
pip_h=${size#*x}

id=${2:-$(yabai -m query --windows --window | jq -r '.id // empty')}
[ -n "$id" ] || exit 1
state="${TMPDIR:-/tmp}/yabai-pip-$id"

win() { yabai -m query --windows --window "$id" | jq -r "$1"; }

# set_flag float|sticky true|false
set_flag() {
  [ "$(win ".\"is-$([ "$1" = float ] && echo floating || echo "$1")\"")" = "$2" ] ||
    yabai -m window "$id" --toggle "$1"
}

# Move first: macOS will not grow a window past the screen edge it is sitting against.
place() { # x y w h
  yabai -m window "$id" --move "abs:$1:$2"
  sleep 0.1
  yabai -m window "$id" --resize "abs:$3:$4"
}

frame() { win '.frame | "\(.x|round) \(.y|round) \(.w|round) \(.h|round)"'; }

read -r dx dy dw dh < <(yabai -m query --displays --display "$(win .display)" |
  jq -r '.frame | "\(.x|round) \(.y|round) \(.w|round) \(.h|round)"')

# near "x y w h" "x y w h": same frame, give or take 2px of rounding
near() {
  local a b i d
  read -ra a <<<"$1"
  read -ra b <<<"$2"
  [ ${#a[@]} -eq 4 ] && [ ${#b[@]} -eq 4 ] || return 1
  for i in 0 1 2 3; do
    d=$((a[i] - b[i]))
    [ "${d#-}" -le 2 ] || return 1
  done
}

# State file: line 1 is "floating x y w h" from before PiP, line 2 the frame PiP ended up with.
original=$(sed -n 1p "$state" 2>/dev/null)
parked=$(sed -n 2p "$state" 2>/dev/null)
sticky=$(win '."is-sticky"')

if [ "$sticky" = true ] && near "$(frame)" "$parked"; then
  read -r floating x y w h <<<"$original"
  set_flag sticky false
  set_flag float "$floating"
  yabai -m window "$id" --sub-layer auto # below for tiled windows, normal for floating
  [ "$floating" = true ] && place "$x" "$y" "$w" "$h"
  rm -f "$state"
else
  if [ "$sticky" != true ]; then
    original="$(win '."is-floating"') $(frame)"
  elif [ -z "$original" ]; then # already sticky, origin unknown: go back to the center
    original="true $((dx + dw / 4)) $((dy + dh / 4)) $((dw / 2)) $((dh / 2))"
  fi
  set_flag float true
  set_flag sticky true
  yabai -m window "$id" --sub-layer above
  # Start away from the edges so there is room to grow. Apps may pick their own size (mpv
  # keeps the video's aspect ratio), so anchor whatever size they settle on.
  place "$((dx + dw - MARGIN_X - pip_w - 50))" "$((dy + dh - MARGIN_Y - pip_h - 50))" "$pip_w" "$pip_h"
  for _ in 1 2 3 4 5; do
    sleep 0.1
    read -r x y w h < <(frame)
    tx=$((dx + dw - MARGIN_X - w))
    ty=$((dy + dh - MARGIN_Y - h))
    near "$x $y $w $h" "$tx $ty $w $h" && break
    yabai -m window "$id" --move "abs:$tx:$ty"
  done
  printf '%s\n%s\n' "$original" "$(frame)" >"$state"
fi

sketchybar --trigger window_focus
