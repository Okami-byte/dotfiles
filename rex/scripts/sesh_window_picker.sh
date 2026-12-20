#!/bin/sh
# Pick a tab (sesh window) in the current Rex session.
# Rex port of the tmux `prefix W` binding: preview and kill use rex instead of tmux.
#   enter:  go to the tab, or create one named after the query
#   ctrl-x: close the highlighted tab

choice=$(sesh window list |
	fzf --reverse --no-sort \
		--prompt "󰑃  " \
		--border-label " Windows " \
		--header "enter: go/create · ctrl-x: kill" \
		--preview "rex capture -w {} --trim" \
		--preview-window right,65% \
		--bind enter:accept-or-print-query \
		--bind "ctrl-x:execute-silent(rex window close {})+reload(sesh window list)")
[ -n "$choice" ] || exit 0

# sesh makes the tab active on the server, but the app doesn't follow
# server-side tab changes, so send the app to that exact session and tab.
sesh window connect "$choice" >/dev/null || exit
[ -n "$SESH_REX_CLIENT" ] || exit 0
target=$(rex api call session.view -s "$REX_BLOCK" | jq -r '"\(.session_id) \(.active_window_id)"') || exit
set -- $target
rex -C "$SESH_REX_CLIENT" do session.select session_id="$1" window_id="$2"
