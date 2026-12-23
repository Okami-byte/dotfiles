#!/usr/bin/env bash
# Picture-in-picture toggle for the focused window (or the window id in $1).
#   enter: float, shrink into the bottom right corner, show on every space, keep on top
#   leave: undo all of that and put the window back where it was
# Pressing it on a PiP window that was moved or resized snaps it back to the corner.
#
# yabai only has *toggles* for float and sticky, so check the current state before each
# one. Toggling blindly tiled apps that already float (manage=off, e.g. mpv), which made
# the resize fail and left sticky out of step.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# Measured on the 1800x1169 display: 443 wide, 16:9, 15px from the right, 14px from the
# bottom. The width scales with the display.
MARGIN_X=15
MARGIN_Y=14

id=${1:-$(yabai -m query --windows --window | jq -r '.id // empty')}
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
pip_w=$((dw * 443 / 1800))
pip_h=$((pip_w * 9 / 16))

in_corner() {
  local x y w h ex ey
  read -r x y w h < <(frame)
  ex=$((x + w - (dx + dw - MARGIN_X)))
  ey=$((y + h - (dy + dh - MARGIN_Y)))
  [ "${ex#-}" -le 2 ] && [ "${ey#-}" -le 2 ] && [ "$w" -le $((pip_w + 2)) ]
}

if [ "$(win '."is-sticky"')" = true ] && in_corner; then
  yabai -m window "$id" --sub-layer normal
  set_flag sticky false
  if [ -f "$state" ]; then
    read -r floating x y w h <"$state"
    rm -f "$state"
    set_flag float "$floating"
    [ "$floating" = true ] && place "$x" "$y" "$w" "$h"
  else
    yabai -m window "$id" --grid 4:4:1:1:2:2
  fi
else
  # Already sticky means it is a PiP window that was moved: keep the original position.
  [ "$(win '."is-sticky"')" = true ] || echo "$(win '."is-floating"') $(frame)" >"$state"
  set_flag float true
  set_flag sticky true
  yabai -m window "$id" --sub-layer above
  # Apps may pick their own size (mpv keeps the video's aspect ratio), so anchor whatever
  # size they settle on, and retry while they are still adjusting.
  yabai -m window "$id" --resize "abs:$pip_w:$pip_h"
  for _ in 1 2 3 4 5; do
    sleep 0.1
    read -r _ _ w h < <(frame)
    yabai -m window "$id" --move "abs:$((dx + dw - MARGIN_X - w)):$((dy + dh - MARGIN_Y - h))"
    sleep 0.1
    in_corner && break
    yabai -m window "$id" --resize "abs:$pip_w:$pip_h"
  done
fi

sketchybar --trigger window_focus
