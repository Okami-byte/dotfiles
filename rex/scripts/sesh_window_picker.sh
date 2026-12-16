#!/bin/sh
# Pick a tab (sesh window) in the current Rex session.
# Rex port of the tmux `prefix W` binding: preview and kill use rex instead of tmux.
#   enter:  go to the tab, or create one named after the query
#   ctrl-x: close the highlighted tab

sesh window list |
	fzf --reverse --no-sort \
		--prompt "󰑃  " \
		--border-label " Windows " \
		--header "enter: go/create · ctrl-x: kill" \
		--preview "rex capture -w {} --trim" \
		--preview-window right,65% \
		--bind enter:accept-or-print-query \
		--bind "ctrl-x:execute-silent(rex window close {})+reload(sesh window list)" |
	xargs -I{} sesh window connect {}
