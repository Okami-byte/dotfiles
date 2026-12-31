#!/usr/bin/env bash
# Run from the OSC 133 hooks (fish sends the sequences): when a shell command of
# @command_notify_seconds (default 30) or more ends in a pane you can't see (its
# session is detached or its window is in the background), ding and pop a toast:
# green when it worked, red with the exit status when it failed.
#
#   command_done_notify.sh started  <pane>                    remember the command's name
#   command_done_notify.sh finished <pane> <seconds> <status>
set -uo pipefail

# Full-screen and long-lived tools you quit yourself: no toast when they end.
IGNORE='^(claude|nvim|vim|ssh|man|less|lazygit|yazi|btop|htop|spotatui)$'

mode="${1:-}" pane="${2:-}"
[ -n "$pane" ] || exit 0

if [ "$mode" = started ]; then
  # The hook fires before the command takes over the pane. Wait out the 3s that
  # @command_busy in tmux.conf waits: setting the option then also redraws the
  # pane borders, so the spinner and timer appear (borders only redraw on events).
  sleep 3
  read -r running cmd < <(tmux display-message -p -t "$pane" '#{pane_command_running} #{pane_current_command}' 2>/dev/null) || exit 0
  [ "$running" = 1 ] || exit 0
  tmux set-option -p -t "$pane" @last_command "$cmd"
  # ...and the status lines, so the tab spinner shows now, not at the next status-interval.
  tmux list-clients -F '#{client_name}' | while read -r c; do tmux refresh-client -S -t "$c"; done
  exit 0
fi

[ "$mode" = finished ] || exit 0
secs="${3:-0}" status="${4:-0}"
cmd="$(tmux display-message -p -t "$pane" '#{@last_command}' 2>/dev/null)"
tmux set-option -p -u -t "$pane" @last_command 2>/dev/null # also redraws, clearing the spinner
min="$(tmux show-option -gqv @command_notify_seconds)"
[ "$secs" -ge "${min:-30}" ] 2>/dev/null || exit 0

read -r attached active where < <(tmux display-message -p -t "$pane" \
  '#{session_attached} #{window_active} #{session_name}:#{window_index}' 2>/dev/null) || exit 0
[ "${attached:-0}" != 0 ] && [ "$active" = 1 ] && exit 0
[[ ${cmd:-} =~ $IGNORE ]] && exit 0

if [ "$secs" -ge 3600 ]; then took="$((secs / 3600))h $((secs % 3600 / 60))m"
elif [ "$secs" -ge 60 ]; then took="$((secs / 60))m $((secs % 60))s"
else took="${secs}s"; fi

toast="$(dirname "${BASH_SOURCE[0]}")/toast.sh"
if [ "$status" = 0 ]; then
  exec "$toast" -b -c '156;207;216' -f '󰄬' -T ' Done ' "${cmd:-command} finished · $took" "$where · prefix + f"
else
  exec "$toast" -b -c '235;111;146' -f '󰅖' -T ' Failed ' "${cmd:-command} failed ($status) · $took" "$where · prefix + f"
fi
