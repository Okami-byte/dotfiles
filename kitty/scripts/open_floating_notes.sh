#!/usr/bin/env bash

CONFIG_DIR="$HOME/.dotfiles/kitty/scripts"
CONFIG_FILE="$CONFIG_DIR/quick-access-terminal-daily.conf"
NOTES_DIR="$HOME/Notes/04 - Daily"

# margin_bottom sets the height: the conf's value suits the external screen,
# the shorter built-in MacBook screen (1169pt tall) needs a smaller margin
MARGIN_BOTTOM=800
DISPLAY_HEIGHT=$(/opt/homebrew/bin/yabai -m query --displays --display | /opt/homebrew/bin/jq '.frame.h | floor')
[ "${DISPLAY_HEIGHT:-0}" -lt 1300 ] && MARGIN_BOTTOM=450

# Toggles the daily note: first run launches nvim, later runs show/hide it
# shellcheck disable=SC2016  # $1 is meant to expand inside sh -c
/opt/homebrew/bin/kitten quick-access-terminal \
  --instance-group daily \
  -c "$CONFIG_FILE" \
  -o margin_bottom="$MARGIN_BOTTOM" \
  sh -c 'cd "$1" && exec /opt/homebrew/bin/nvim -c "Obsidian today"' _ "$NOTES_DIR"

exit 0
