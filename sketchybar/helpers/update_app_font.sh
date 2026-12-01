#!/usr/bin/env bash
# Pull the latest sketchybar-app-font release: the font into ~/Library/Fonts and
# the matching icon_map.lua into helpers/. Both come from the same release so the
# map never references glyphs the installed font lacks.
#   usage: update_app_font.sh [tag]   (default: latest)
set -euo pipefail

REPO="kvndrsslr/sketchybar-app-font"
TAG="${1:-$(gh release view -R "$REPO" --json tagName -q .tagName)}"
HELPERS="$(cd "$(dirname "$0")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

gh release download "$TAG" -R "$REPO" -D "$TMP" -p sketchybar-app-font.ttf -p icon_map.lua

# Sanity check before replacing anything: the map must load and return a table.
lua -e "assert(type(dofile('$TMP/icon_map.lua')) == 'table')"

install -m 644 "$TMP/sketchybar-app-font.ttf" "$HOME/Library/Fonts/sketchybar-app-font.ttf"
{ echo "-- Generated: sketchybar-app-font $TAG ($REPO). Do not edit; run update_app_font.sh."
  cat "$TMP/icon_map.lua"; } > "$HELPERS/icon_map.lua"

echo "Installed sketchybar-app-font $TAG"
command -v brew >/dev/null && brew services restart sketchybar >/dev/null && echo "Restarted sketchybar"
