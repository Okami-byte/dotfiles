#!/usr/bin/env bash
# Show or hide a WezTerm popup: toggle_popup.sh <config file> <window title>
# First run opens it. Later runs hide it, or bring it to the current space.
# Works with yabai or rift (scripts/wm.sh current).
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

config="$HOME/.dotfiles/wezterm/$1"
title="$2"

set_visible() {
  osascript -e "tell application \"System Events\" to set visible of (first process whose unix id is $pid) to $1"
}

if [[ "$("$HOME/.dotfiles/scripts/wm.sh" current)" == rift ]]; then
  find_window() {
    rift-cli query workspaces | jq -c --arg t "$title" '
      first(.[] | .index as $ws | .windows[] | select(.app_name == "WezTerm" and .title == $t) | . + {ws: $ws})'
  }
  window=$(find_window)
  # rift doesn't list hidden apps' windows: find the popup's own WezTerm by its
  # config file, unhide it, then look again (instead of opening a second one)
  if [[ -z "$window" ]] && pid=$(pgrep -f -- "--config-file $config" | head -1) && [[ -n "$pid" ]]; then
    set_visible true
    sleep 0.2
    window=$(find_window)
  fi
  if [[ -z "$window" ]]; then
    open -n -a WezTerm --args --config-file "$config" start --always-new-process
    exit
  fi
  read -r id idx pid ws focused < <(jq -r '[(.id | tojson), .id.idx, .id.pid, .ws, .is_focused] | @tsv' <<<"$window")
  if [[ "$focused" == "true" ]]; then
    set_visible false
    exit
  fi
  # rift has no "hidden" flag and can't focus a hidden app's window: always unhide
  set_visible true
  here=$(rift-cli query workspaces | jq '.[] | select(.is_active) | .index')
  [[ "$ws" != "$here" ]] && rift-cli execute workspace move-window "$here" "$idx" >/dev/null
  rift-cli execute window focus --window-id "$id" >/dev/null
  exit
fi

window=$(yabai -m query --windows | jq -c --arg t "$title" 'first(.[] | select(.app == "WezTerm" and .title == $t))')

if [[ -z "$window" ]]; then
  open -n -a WezTerm --args --config-file "$config" start --always-new-process
  exit
fi

read -r id pid space focused hidden < <(jq -r '[.id, .pid, .space, ."has-focus", ."is-hidden"] | @tsv' <<<"$window")

if [[ "$focused" == "true" ]]; then
  set_visible false
  exit
fi

here=$(yabai -m query --spaces --space | jq '.index')
[[ "$space" != "$here" ]] && yabai -m window "$id" --space "$here"
[[ "$hidden" == "true" ]] && set_visible true
yabai -m window --focus "$id"
