#!/usr/bin/env bash
# Show or hide a WezTerm popup: toggle_popup.sh <config file> <window title>
# First run opens it. Later runs hide it, or bring it to the current space.
export PATH="/opt/homebrew/bin:$PATH"

config="$HOME/.dotfiles/wezterm/$1"
title="$2"

set_visible() {
  osascript -e "tell application \"System Events\" to set visible of (first process whose unix id is $pid) to $1"
}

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
