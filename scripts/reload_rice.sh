#!/usr/bin/env bash
# Restart the active window manager (yabai or rift), its hotkeys, SketchyBar and borders.
# Key: lctrl + alt - r (skhd for yabai, rift/config.toml for rift)

set -eou pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

wm=$("$HOME/.dotfiles/scripts/wm.sh" current)

if [[ "$wm" == rift ]]; then
  for cmd in rift-cli brew; do
    command -v "$cmd" >/dev/null 2>&1 || echo "Not found: $cmd"
  done
  for serv in sketchybar borders; do
    brew services restart "$serv"
  done
  # Last: when the key runs this, rift is its parent, and restarting rift ends it
  "$HOME/.dotfiles/scripts/wm.sh" rift-service restart || echo "rift : didn't work"
else
  for cmd in skhd yabai brew; do
    command -v "$cmd" >/dev/null 2>&1 || echo "Not found: $cmd"
  done
  for app in skhd yabai; do
    "$app" --restart-service || echo "$app : didn't work"
  done
  for serv in sketchybar borders; do
    brew services restart "$serv"
  done
fi
