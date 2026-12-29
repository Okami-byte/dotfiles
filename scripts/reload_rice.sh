#!/usr/bin/env bash
# Restart the active window manager (yabai or rift), skhd, SketchyBar and borders.
# skhd: lctrl + alt - r

set -eou pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

wm=$("$HOME/.dotfiles/scripts/wm.sh" current)
wm_cmd=$wm
[[ "$wm" == rift ]] && wm_cmd=rift-cli

for cmd in skhd "$wm_cmd" brew; do
  command -v "$cmd" >/dev/null 2>&1 || echo "Not found: $cmd"
done

if [[ "$wm" == rift ]]; then
  rift-cli service restart || echo "rift : didn't work"
else
  yabai --restart-service || echo "yabai : didn't work"
fi
skhd --restart-service || echo "skhd : didn't work"

for serv in sketchybar borders; do
  brew services restart "$serv"
done
