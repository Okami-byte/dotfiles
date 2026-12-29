#!/usr/bin/env bash

CONFIG_DIR="$HOME/.dotfiles/kitty/scripts"
CONFIG_FILE="$CONFIG_DIR/quick-access-terminal-center.conf"

# skhd runs commands from /, and the shell inherits that cwd, so start in $HOME
cd "$HOME" || exit 1

# Toggles the scratchpad: first run launches it, later runs show/hide it
/opt/homebrew/bin/kitten quick-access-terminal \
  --instance-group scratch \
  -c "$CONFIG_FILE"

exit 0
