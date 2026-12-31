#!/bin/sh
# Show the pane top border only in windows that are split; in the rest only
# floating panes get one, so their titles still show.
# Runs from tmux hooks; updates every window so the hook's target doesn't matter.
# Counts tiled panes only: floating ones (popups, notifications) are not a split.
tmux list-panes -a -F '#{window_id} #{pane_floating_flag}' |
  awk '{ n[$1] += 0 } $2 == 0 { n[$1]++ } END { for (w in n) print w, n[w] }' |
  while read -r id n; do
    if [ "$n" -gt 1 ]; then s=top; else s=top-floating; fi
    tmux set -w -t "$id" pane-border-status "$s"
  done
