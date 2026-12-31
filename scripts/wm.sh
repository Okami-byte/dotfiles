#!/usr/bin/env bash
# Switch the tiling window manager between yabai and rift, or ask which one is active.
#   wm.sh rift      stop yabai and skhd, start rift (its keys are in rift/config.toml)
#   wm.sh yabai     stop rift, start yabai and skhd (skhd/skhdrc is the yabai keymap)
#   wm.sh rift-service restart|start|stop   rift's own service command, with a plain PATH
#   wm.sh current   print "rift" or "yabai" (SketchyBar, the window picker, the notes
#                   popup and reload_rice.sh ask this)
#
# The choice sticks across logins: the other window manager's launch agents are
# disabled with launchctl (their plists are kept as they are), and rift's service
# is only installed while rift is in use.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
GUI="gui/$(id -u)"
RIFT_PLIST="$HOME/Library/LaunchAgents/git.acsandmann.rift.plist"
YABAI_LABEL=com.asmvik.yabai
SKHD_LABEL=com.koekeishiya.skhd

# rift writes the PATH of whoever runs `rift service install|start|restart` into its
# launch agent, and its exec keys inherit it. Always hand it this plain one.
rift_service() {
  case "$1" in start | restart) stop_stray_rift ;; esac
  env PATH="/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
    rift service "$@"
}

# Only one rift can run. A Rift.app opened outside the launch agent (Finder,
# Spotlight, Raycast, open -a) gets a bare PATH, so its run_on_start and exec keys
# can't find Homebrew tools, and the agent's own copy exits at once while launchd
# retries every 10s. Stop every rift that isn't the agent's (or its
# --recover-windows helper) so the agent's copy takes over. If the stray copy is
# what ran this script, the script may end here; launchd still brings rift back.
stop_stray_rift() {
  local agent pid ppid strays=()
  agent=$(launchctl print "$GUI/git.acsandmann.rift" 2>/dev/null | awk '$1 == "pid" {print $3; exit}')
  for pid in $(pgrep -x rift); do
    ppid=$(ps -o ppid= -p "$pid" | tr -d ' ')
    [[ -n "$agent" && ("$pid" == "$agent" || "$ppid" == "$agent") ]] && continue
    strays+=("$pid")
  done
  ((${#strays[@]})) || return 0
  echo "Stopping rift not started by its launch agent: ${strays[*]}" >&2
  kill "${strays[@]}" 2>/dev/null
  for _ in $(seq 20); do # up to ~5s for them to save the layout and exit
    kill -0 "${strays[@]}" 2>/dev/null || return 0
    sleep 0.25
  done
}

current() {
  if pgrep -xq rift; then
    echo rift
  elif pgrep -xq yabai; then
    echo yabai
  elif [[ -f "$RIFT_PLIST" ]]; then
    echo rift # nothing running yet (early at login): rift's service is installed
  else
    echo yabai
  fi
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

# off <label>: stop a launch agent and keep it from starting at login
off() {
  launchctl disable "$GUI/$1" 2>/dev/null
  launchctl bootout "$GUI/$1" 2>/dev/null
}

# on <label> <plist>: allow a launch agent at login and start it now
on() {
  launchctl enable "$GUI/$1" 2>/dev/null
  launchctl bootstrap "$GUI" "$2" 2>/dev/null
  launchctl kickstart "$GUI/$1" 2>/dev/null
}

case "$1" in
  current)
    current
    ;;
  rift-service) # rift-service <install|start|stop|restart|uninstall>, with the plain PATH
    shift
    rift_service "$@"
    ;;
  rift)
    off "$YABAI_LABEL"
    off "$SKHD_LABEL"
    rift_service install >/dev/null 2>&1
    rift_service restart >/dev/null 2>&1 || rift_service start >/dev/null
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
    rift_service stop >/dev/null 2>&1
    rift_service uninstall >/dev/null 2>&1
    [[ -f "$HOME/Library/LaunchAgents/$YABAI_LABEL.plist" ]] || yabai --install-service
    [[ -f "$HOME/Library/LaunchAgents/$SKHD_LABEL.plist" ]] || skhd --install-service
    on "$YABAI_LABEL" "$HOME/Library/LaunchAgents/$YABAI_LABEL.plist"
    on "$SKHD_LABEL" "$HOME/Library/LaunchAgents/$SKHD_LABEL.plist"
    wait_for yabai -m query --spaces && echo "yabai is running"
    sketchybar --reload
    ;;
  *)
    echo "usage: $(basename "$0") rift|yabai|current|rift-service <cmd>" >&2
    exit 1
    ;;
esac
