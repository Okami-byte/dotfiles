#!/usr/bin/env bash
# Run from the alert-bell hook: when a window in a session nobody is looking at
# rings (e.g. Claude finished in another sesh session), ding every attached
# client and say where. Bells in an attached session already reach the terminal
# through bell-action, so they are left alone.
#
#   claude_bell_notify.sh <session-name>
set -uo pipefail

session="${1:-}"
[ -n "$session" ] || exit 0

# tmux-claude-hatch's popup sessions forward their bell to the origin window,
# which rings again from that session; handling both would ding twice.
prefix="$(tmux show-option -gqv @claude_session_prefix)"
case "$session" in "${prefix:-claude-}"*) exit 0 ;; esac

[ "$(tmux display-message -p -t "$session" '#{session_attached}' 2>/dev/null)" = 0 ] || exit 0

tmux list-clients -F '#{client_tty}' 2>/dev/null | while IFS= read -r tty; do
  [ -n "$tty" ] && printf '\a' 2>/dev/null >"$tty"
done
tmux display-message -d 4000 "🔔 Claude needs you in: $session  (prefix + A to jump)"
exit 0
