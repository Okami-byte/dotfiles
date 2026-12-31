#!/usr/bin/env bash
# Pick any pane in any tmux session and jump to it with `sesh connect <pane id>`
# (sesh >= 2.40 focuses the exact pane). The picker's own pane is left out.
# A query that matches no pane is handed to `sesh window connect`, which
# creates that window in the current session (a [[window]] name or directory).
# enter: go/create · ctrl-x: kill pane
set -euo pipefail

list() {
  tmux list-panes -a -F $'#{pane_id}\t#{session_name}:#{window_index}.#{pane_index}\t#{window_name}\t#{pane_current_command}\t#{s|^'"$HOME"'|~|:pane_current_path}' |
    awk -F'\t' -v self="${TMUX_PANE:-}" '$1 != self' | sed -E "s/#\[[^]]*\]//g" |
    column -t -s $'\t'
}
export -f list

target=$(list | fzf --reverse --no-sort --prompt "󰑃  " --border-label " Panes " \
  --header "enter: go/create window · ctrl-x: kill" \
  --bind enter:accept-or-print-query \
  --with-nth 2.. \
  --preview "tmux capture-pane -ep -t {1}" --preview-window right,65% \
  --bind "ctrl-x:execute-silent(tmux kill-pane -t {1})+reload(bash -c list)") || exit 0

# A picked row starts with its pane id; anything else is the typed query.
if [[ $target =~ ^(%[0-9]+)[[:space:]] ]]; then
  sesh connect --switch "${BASH_REMATCH[1]}"
elif [ -n "$target" ]; then
  sesh window connect "$target"
fi
