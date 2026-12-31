#!/usr/bin/env bash
# Pick any pane in any tmux session and jump to it with `sesh connect <pane id>`
# (sesh >= 2.40 focuses the exact pane). The picker's own pane is left out.
# enter: go · ctrl-x: kill pane
set -euo pipefail

list() {
  tmux list-panes -a -F $'#{pane_id}\t#{session_name}:#{window_index}.#{pane_index}\t#{window_name}\t#{pane_current_command}\t#{s|^'"$HOME"'|~|:pane_current_path}' |
    awk -F'\t' -v self="${TMUX_PANE:-}" '$1 != self' | sed -E "s/#\[[^]]*\]//g" |
    column -t -s $'\t'
}
export -f list

target=$(list | fzf --reverse --no-sort --prompt "󰑃  " --border-label " Panes " \
  --header "enter: go · ctrl-x: kill" \
  --with-nth 2.. \
  --preview "tmux capture-pane -ep -t {1}" --preview-window right,65% \
  --bind "ctrl-x:execute-silent(tmux kill-pane -t {1})+reload(bash -c list)" |
  awk '{print $1}') || exit 0

[ -n "$target" ] && sesh connect --switch "$target"
