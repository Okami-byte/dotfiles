#!/bin/sh
# Run from Claude Code hooks (~/.claude/settings.json): records whether the Claude
# in this tmux pane is working, as the pane option @claude_state, which
# @claude_busy in tmux.conf reads for the spinning star and the busy count.
# The title alone can't tell: Claude Code shows its idle ✳ while running tools.
#
#   claude_state.sh busy    UserPromptSubmit, PostToolUse
#   claude_state.sh idle    Stop, Notification (waiting for you)
#   claude_state.sh clear   SessionEnd
cat >/dev/null 2>&1 # the hook's JSON on stdin is not needed
[ -n "${TMUX_PANE:-}" ] || exit 0
state="${1:-}"

cur="$(tmux display-message -p -t "$TMUX_PANE" '#{@claude_state}' 2>/dev/null)" || exit 0
case "$state" in
  busy | idle) [ "$cur" = "$state" ] && exit 0
    tmux set-option -p -t "$TMUX_PANE" @claude_state "$state" ;;
  clear) [ -z "$cur" ] && exit 0
    tmux set-option -p -u -t "$TMUX_PANE" @claude_state ;;
  *) exit 0 ;;
esac
# Redraw status lines now, so tabs and the busy count don't wait for status-interval.
tmux list-clients -F '#{client_name}' 2>/dev/null | while read -r c; do
  tmux refresh-client -S -t "$c" 2>/dev/null
done
exit 0
