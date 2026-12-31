#!/usr/bin/env bash
# A small notification in the top-right corner of what every attached client
# shows: a floating pane with a thin border, opened with -d so it never takes
# focus, which closes itself. A client whose window is too narrow, or a tmux
# without floating panes, gets a status-line message instead.
#
#   toast.sh [-b] [-c R;G;B] [-f 'frame frame ...'] [-T title] <text> [subtext]
#     -b  ring the bell on every client's terminal too
#     -c  colour of the icon and text, as 24-bit "R;G;B" (default rose-pine gold)
#     -f  icon frames, space separated; more than one animates the icon
#     -T  title on the border
#
#   toast.sh --body <secs> <R;G;B> <frames> <text> <subtext>   the pane's own body
set -uo pipefail

TOAST_SECS=5
TOAST_W=42 # columns, border included
TOAST_H=4  # lines, border included

if [ "${1:-}" = --body ]; then
  secs=$2 colour=$3 text=$5 sub=$6
  read -ra frames <<<"$4"
  [ "${#frames[@]}" -gt 0 ] || frames=(' ')
  printf '\033[?25l\033[2;1H \033[38;2;110;106;134m%s\033[0m' "$sub"
  for ((i = 0; i < secs * 4; i++)); do
    printf '\033[1;1H\033[2K \033[1;38;2;%sm%s %s\033[0m' "$colour" "${frames[i % ${#frames[@]}]}" "$text"
    sleep 0.25
  done
  exit 0
fi

bell=0 colour='246;193;119' frames='' title=''
while getopts 'bc:f:T:' opt; do
  case $opt in
    b) bell=1 ;;
    c) colour=$OPTARG ;;
    f) frames=$OPTARG ;;
    T) title=$OPTARG ;;
    *) exit 2 ;;
  esac
done
shift $((OPTIND - 1))
text="${1:-}" sub="${2:-}"
[ -n "$text" ] || exit 0

# Keep both lines inside the box (border, a space each side, icon).
fit() { local max=$((TOAST_W - 6)); if [ "${#1}" -gt "$max" ]; then printf '%s…' "${1:0:max-1}"; else printf '%s' "$1"; fi; }
text=$(fit "$text") sub=$(fit "$sub")

self="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
body="bash $(printf '%q' "$self") --body $TOAST_SECS $(printf '%q' "$colour") $(printf '%q' "$frames") $(printf '%q' "$text") $(printf '%q' "$sub")"

tmux list-clients -F $'#{client_tty}\t#{client_name}\t#{pane_id}\t#{window_width}' 2>/dev/null |
  while IFS=$'\t' read -r tty client pane width; do
    [ "$bell" = 1 ] && [ -n "$tty" ] && printf '\a' 2>/dev/null >"$tty"
    # -s gives the toast its own style, so tmux.conf's dimming of inactive panes skips it.
    if [ "${width:-0}" -ge $((TOAST_W + 2)) ] &&
      tmux new-pane -d -A -t "$pane" -B single -s "fg=#e0def4" ${title:+-T "$title"} -x "$TOAST_W" -y "$TOAST_H" \
        -X $((width - TOAST_W - 1)) -Y 0 "$body" 2>/dev/null; then
      continue
    fi
    tmux display-message -c "$client" -d 4000 "${frames%% *} $text${sub:+  ($sub)}"
  done
exit 0
