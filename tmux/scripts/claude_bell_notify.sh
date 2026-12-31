#!/usr/bin/env bash
# Run from the alert-bell hook: when a window in a session nobody is looking at
# rings (e.g. Claude finished in another sesh session), ding every attached
# client and pop a small notification in the top-right corner of what it shows.
# The notification is a floating pane opened with -d, so it never takes focus,
# and it closes itself. Bells in an attached session already reach the
# terminal through bell-action, so they are left alone.
#
#   claude_bell_notify.sh <session-name>
#   claude_bell_notify.sh --toast <session-name>   body of the notification pane
set -uo pipefail

TOAST_SECS=5
TOAST_W=42 # columns, border included
TOAST_H=4  # lines, border included

if [ "${1:-}" = --toast ]; then
  printf '\033[1;33m 🔔 Claude needs you\033[0m\n \033[36m%s\033[0m \033[90m· prefix + A\033[0m' "${2:-}"
  sleep "$TOAST_SECS"
  exit 0
fi

session="${1:-}"
[ -n "$session" ] || exit 0

# tmux-claude-hatch's popup sessions forward their bell to the origin window,
# which rings again from that session; handling both would ding twice.
prefix="$(tmux show-option -gqv @claude_session_prefix)"
case "$session" in "${prefix:-claude-}"*) exit 0 ;; esac

[ "$(tmux display-message -p -t "$session" '#{session_attached}' 2>/dev/null)" = 0 ] || exit 0

self="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
# Keep the name short enough for the box.
name="$session"
[ "${#name}" -gt $((TOAST_W - 18)) ] && name="${name:0:$((TOAST_W - 19))}…"

tmux list-clients -F $'#{client_tty}\t#{client_name}\t#{pane_id}\t#{window_width}' 2>/dev/null |
  while IFS=$'\t' read -r tty client pane width; do
    [ -n "$tty" ] && printf '\a' 2>/dev/null >"$tty"
    if [ "${width:-0}" -ge $((TOAST_W + 2)) ] &&
      tmux new-pane -d -t "$pane" -B heavy -x "$TOAST_W" -y "$TOAST_H" \
        -X $((width - TOAST_W - 1)) -Y 0 \
        "bash $(printf '%q' "$self") --toast $(printf '%q' "$name")" 2>/dev/null; then
      continue
    fi
    # Narrow window, or a tmux without floating panes: the status-line message.
    tmux display-message -c "$client" -d 4000 "🔔 Claude needs you in: $session  (prefix + A to jump)"
  done
exit 0
