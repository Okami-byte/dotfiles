#!/bin/sh
# Show the pane top border only in windows that are split.
# Runs from tmux hooks; updates every window so the hook's target doesn't matter.
tmux list-windows -a -F '#{window_id} #{window_panes}' | while read -r id n; do
  if [ "$n" -gt 1 ]; then s=top; else s=off; fi
  tmux set -w -t "$id" pane-border-status "$s"
done
