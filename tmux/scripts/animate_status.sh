#!/usr/bin/env bash
# Adds animations to the theme's status line. Run after TPM, since the theme
# (tokyo-night-tmux) sets these formats itself and would overwrite them.
#   window tabs: Claude's star while a Claude in the window works, a spinner
#                for a long shell command, a ringing bell after a bell
#   status-left: blinking prefix icon, and the number of busy Claudes in every
#                session (tmux-claude-hatch's included) beside the session name
# Uses @claude_busy, @command_busy, @claude_spin and @spin from tmux.conf.
# A pattern the theme no longer has is skipped, never an error.
set -uo pipefail

fg='#e0def4' # text colour of the theme's tabs, restored after each icon
tab="#{?#{P:#{E:@claude_busy}}, #[fg=#c4a7e7]#{E:@claude_spin}#[fg=$fg],}"
tab+="#{?#{P:#{E:@command_busy}}, #[fg=#9ccfd8]#{E:@spin}#[fg=$fg],}"
tab+="#{?window_bell_flag, #[fg=#eb6f92]#{A/4:󰂞,󰂚}#[fg=$fg],}"

for opt in window-status-format window-status-current-format; do
  v="$(tmux show-option -gv "$opt")"
  case $v in *'@claude_busy'*) continue ;; esac # already done
  case $v in *'#W'*) tmux set-option -g "$opt" "${v/\#W/#W$tab}" ;; esac
done

v="$(tmux show-option -gv status-left)"
case $v in *'@claude_busy'*) exit 0 ;; esac
blink='#{A/3:󰠠,#[dim]󰠠#[nodim]} '
v="${v/󰠠 /$blink}"
busy='#{S:#{W:#{P:#{E:@claude_busy}}}}'
v+="#{?$busy,#[fg=#c4a7e7 bg=default nobold]#{E:@claude_spin} #{n:$busy} ,}"
tmux set-option -g status-left "$v"
