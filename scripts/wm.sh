#!/usr/bin/env bash
# Switch the tiling window manager between yabai and rift, or ask which one is active.
#   wm.sh rift      stop yabai, start rift, load skhd/rift.skhdrc, reload SketchyBar
#   wm.sh yabai     stop rift, start yabai, load skhd/yabai.skhdrc, reload SketchyBar
#   wm.sh current   print "rift" or "yabai" (SketchyBar, the window picker and
#                   reload_rice.sh ask this)
#
# The choice sticks across logins: the other WM's launch agent is removed, and the
# skhd/wm.skhdrc link (untracked) points at the matching keymap.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
DOTFILES="$HOME/.dotfiles"
LINK="$DOTFILES/skhd/wm.skhdrc"

current() {
  if pgrep -xq rift; then
    echo rift
  elif pgrep -xq yabai; then
    echo yabai
  else
    # nothing running yet (early at login): go by the skhd keymap link
    case "$(readlink "$LINK" 2>/dev/null)" in
      *rift*) echo rift ;;
      *) echo yabai ;;
    esac
  fi
}

use_keymap() {
  ln -sfn "$1.skhdrc" "$LINK"
  skhd --reload 2>/dev/null || skhd --restart-service
}

# rift-cli blocks (rather than failing) while rift isn't up, so cap each try
if command -v gtimeout &>/dev/null; then
  capped() { gtimeout 2 "$@"; }
else
  capped() { "$@"; }
fi

wait_for() { # wait_for <command...>: up to ~10s for it to succeed
  for _ in $(seq 20); do
    capped "$@" &>/dev/null && return 0
    sleep 0.5
  done
  return 1
}

case "$1" in
  current)
    current
    ;;
  rift)
    yabai --stop-service 2>/dev/null
    yabai --uninstall-service 2>/dev/null
    rift service install 2>/dev/null
    rift service start
    use_keymap rift
    if wait_for rift-cli query displays; then
      echo "rift is running"
    else
      echo "rift isn't answering yet. If macOS asked for Accessibility access, allow Rift"
      echo "in System Settings > Privacy & Security > Accessibility, then run: rift service restart"
    fi
    # rift reloads the bar itself when it starts (config.toml run_on_start); this
    # covers the case where it was already running
    sketchybar --reload
    ;;
  yabai)
    rift service stop 2>/dev/null
    rift service uninstall 2>/dev/null
    yabai --install-service 2>/dev/null
    yabai --start-service
    use_keymap yabai
    wait_for yabai -m query --spaces && echo "yabai is running"
    sketchybar --reload
    ;;
  *)
    echo "usage: $(basename "$0") rift|yabai|current" >&2
    exit 1
    ;;
esac
