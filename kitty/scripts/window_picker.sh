#!/usr/bin/env bash
# Window picker: fuzzy-find any window in a small centered panel.
# Works with yabai or rift, whichever scripts/wm.sh says is active.
# skhd: alt - f (press again to close)
#       opens in WezTerm with WINDOW_PICKER_TERM=wezterm, otherwise in kitty
#   enter   jump to the window (switches space if needed)
#   ctrl-p  pull the window to the current space, then focus it
#   esc     close
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

SELF="$HOME/.dotfiles/kitty/scripts/window_picker.sh"
STATE="/tmp/window_picker_$(id -u)"
PIDFILE="$STATE.pid"   # pid of the picker running inside the panel
RESULT="$STATE.result" # what was picked, read by the launcher after the panel closes
# Logging is off by default. To debug, run with WINDOW_PICKER_DEBUG=1, e.g. in skhdrc:
#   alt - f : WINDOW_PICKER_DEBUG=1 $HOME/.dotfiles/kitty/scripts/window_picker.sh
LOG=/dev/null
[[ "$WINDOW_PICKER_DEBUG" == "1" ]] && LOG="$HOME/.dotfiles/kitty/scripts/window_picker.log"

log() { echo "$(date '+%H:%M:%S') [$1] ${*:2}" >>"$LOG"; }

WM=$("$HOME/.dotfiles/scripts/wm.sh" current)

# rift-cli numbers workspaces from 0; show them from 1 like the bar and alt - N
rift_here() { rift-cli query workspaces | jq '.[] | select(.is_active) | .index'; }

if [[ "$1" == "--run" ]]; then
  # ── Inside the panel: show the list, save the choice, exit ──────────
  echo $$ >"$PIDFILE"
  trap 'rm -f "$PIDFILE"' EXIT
  log run "picker started (pid $$)"

  # id <tab> space <tab> label shown in fzf
  if [[ "$WM" == rift ]]; then
    list=$(rift-cli query workspaces 2>>"$LOG" | jq -r --argjson self "$PPID" '
      .[] | .index as $ws | .windows[] | select(.id.pid != $self)
      | [(.id | tojson), $ws, ($ws + 1), (.app_name // .bundle_id // "?"), .title] | @tsv' \
      | sort -t$'\t' -k2,2n \
      | awk -F'\t' '{ printf "%s\t%s\t[%s]  %-16.16s  %s\n", $1, $2, $3, $4, $5 }')
  else
    list=$(yabai -m query --windows 2>>"$LOG" | jq -r --argjson self "$PPID" '
      .[] | select(.pid != $self) | select(.subrole == "AXStandardWindow" and (."is-minimized" | not))
      | [.id, .space, .app, .title] | @tsv' \
      | sort -t$'\t' -k2,2n \
      | awk -F'\t' '{ printf "%s\t%s\t[%s]  %-16.16s  %s\n", $1, $2, $2, $3, $4 }')
  fi
  log run "$(wc -l <<<"$list" | tr -d ' ') windows listed"

  # Rosé Pine in dark mode, Rosé Pine Dawn in light mode
  if [[ "$(defaults read -g AppleInterfaceStyle 2>/dev/null)" == "Dark" ]]; then
    colors='bg:-1,bg+:#26233a,fg:#908caa,fg+:#e0def4,hl:#ebbcba,hl+:#ebbcba'
    colors+=',border:#403d52,label:#c4a7e7,header:#6e6a86,prompt:#eb6f92,pointer:#c4a7e7,info:#9ccfd8'
  else
    colors='bg:-1,bg+:#f2e9e1,fg:#797593,fg+:#575279,hl:#d7827e,hl+:#d7827e'
    colors+=',border:#dfdad9,label:#907aa9,header:#9893a5,prompt:#b4637a,pointer:#907aa9,info:#56949f'
  fi

  out=$(printf '%s\n' "$list" | fzf \
    --delimiter=$'\t' --with-nth=3 \
    --expect=ctrl-p \
    --reverse --no-scrollbar --info=inline-right \
    --prompt='  ' --pointer='▌' \
    --border=rounded --border-label=' Windows ' \
    --header='enter: jump · ctrl-p: pull here · esc: close' \
    --color="$colors")

  key=$(sed -n 1p <<<"$out")
  sel=$(sed -n 2p <<<"$out")
  if [[ -n "$sel" ]]; then
    # id <tab> space <tab> key
    printf '%s\t%s\t%s\n' "$(cut -f1 <<<"$sel")" "$(cut -f2 <<<"$sel")" "${key:-enter}" >"$RESULT"
    log run "picked: $(cut -f3 <<<"$sel") (key: ${key:-enter})"
  else
    log run "cancelled"
  fi
  exit 0
fi

# ── Launcher (run by skhd) ─────────────────────────────────────────────
# Toggle: if the picker is already open, close it
if [[ -f "$PIDFILE" ]] && pid=$(cat "$PIDFILE") && kill -0 "$pid" 2>/dev/null; then
  log launch "already open (pid $pid), closing"
  kill -TERM "$pid" 2>/dev/null
  pkill -TERM -P "$pid" 2>/dev/null
  rm -f "$PIDFILE"
  exit 0
fi

rm -f "$RESULT"
if [[ "$WM" == rift ]]; then
  here=$(rift_here)
else
  here=$(yabai -m query --spaces --space | jq '.index')
fi
log launch "opening panel on space $here"

# Runs in the foreground: this waits until the panel closes
if [[ "$WINDOW_PICKER_TERM" == "wezterm" ]]; then
  # `open` (not wezterm-gui directly) so macOS gives the new window focus
  open -n -W -a WezTerm --env WINDOW_PICKER_DEBUG="$WINDOW_PICKER_DEBUG" --args \
    --config-file "$HOME/.dotfiles/wezterm/window_picker.lua" \
    start --always-new-process -- "$SELF" --run 2>>"$LOG"
else
  kitten panel \
    --edge=center-sized --columns=90 --lines=16 \
    --layer=overlay --focus-policy=exclusive \
    -o background_opacity=0.60 \
    -o background_blur=95 \
    -o window_padding_width=10 \
    "$SELF" --run 2>>"$LOG"
fi
log launch "panel closed (exit $?)"

[[ -f "$RESULT" ]] || exit 0
IFS=$'\t' read -r id space key <"$RESULT"
rm -f "$RESULT"

if [[ "$WM" == rift ]]; then
  sleep 0.2 # let the panel go and macOS settle focus
  idx=$(jq -r .idx <<<"$id")
  if [[ "$key" == "ctrl-p" ]]; then
    log launch "pulling window $id to workspace $here"
    [[ "$space" != "$here" ]] && rift-cli execute workspace move-window "$here" "$idx" >/dev/null 2>>"$LOG"
    space=$here
  fi
  # rift-cli doesn't follow a window to its workspace when focusing it: go there first
  [[ "$space" != "$here" ]] && rift-cli execute workspace switch "$space" >/dev/null 2>>"$LOG"
  rift-cli execute window focus --window-id "$id" >/dev/null 2>>"$LOG"
  if [[ "$key" == "ctrl-p" ]]; then
    # A floating window won't tile; switch it back to tiled so it joins the layout
    floating=$(rift-cli query workspaces | jq -r --argjson id "$id" '.[].windows[] | select(.id == $id) | .is_floating')
    log launch "pulled window floating: $floating"
    [[ "$floating" == "true" ]] && rift-cli execute window toggle-float >/dev/null 2>>"$LOG"
  fi
  log launch "now on workspace $(rift_here)"
  exit 0
fi

if [[ "$key" == "ctrl-p" ]]; then
  log launch "pulling window $id to space $here"
  yabai -m window "$id" --space "$here" 2>>"$LOG"
  # A floating window won't tile; switch it back to tiled so it joins the layout
  floating=$(yabai -m query --windows --window "$id" | jq '."is-floating"')
  log launch "pulled window floating: $floating"
  [[ "$floating" == "true" ]] && yabai -m window "$id" --toggle float 2>>"$LOG"
  space=$here
fi

# The panel is gone now; give macOS a moment to settle focus, then jump
sleep 0.2
log launch "focusing space $space, window $id"
[[ "$space" != "$here" ]] && yabai -m space --focus "$space" 2>>"$LOG"
yabai -m window --focus "$id" 2>>"$LOG"
log launch "now on space $(yabai -m query --spaces --space | jq '.index'), window $(yabai -m query --windows --window | jq '.id')"
