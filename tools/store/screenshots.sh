#!/bin/bash
# Google Play phone screenshots (1920x1080) rendered from the real game with Godot's movie writer.
#   tools/store/screenshots.sh            -> store/android/screenshot_<n>_<shot>.png
# A temporary override.cfg sets the window to 1920x1080 (4x the 480x270 viewport) and is removed on exit.
# The player's save is never touched: tools/store/shot.gd redirects SaveService to a temp file.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/store/android"
TMP="$(mktemp -d)"
trap 'rm -f "$ROOT/override.cfg"; rm -rf "$TMP"' EXIT
cd "$ROOT"
[ -e override.cfg ] && { echo "override.cfg already exists; not touching it" >&2; exit 1; }
printf '[display]\nwindow/size/window_width_override=1920\nwindow/size/window_height_override=1080\n' > override.cfg
mkdir -p "$OUT"
# n shot frames_to_render frame_to_keep (30 fps, fixed; RNG seeded in shot.gd)
while read -r n shot frames keep; do
  mkdir -p "$TMP/$shot"
  timeout 120 godot --path . --fixed-fps 30 --write-movie "$TMP/$shot/f.png" --quit-after "$frames" \
    -s tools/store/shot.gd -- "$shot" "$TMP/save.json" > "$TMP/$shot.log" 2>&1 || { cat "$TMP/$shot.log"; exit 1; }
  python3 -c "import sys; from PIL import Image; Image.open(sys.argv[1]).convert('RGB').save(sys.argv[2])" \
    "$TMP/$shot/$(printf 'f%08d.png' "$keep")" "$OUT/screenshot_${n}_${shot}.png"
  rm -rf "${TMP:?}/$shot"
  echo "screenshot_${n}_${shot}.png"
done <<'EOF'
1 title 60 59
2 map 60 59
3 flight 200 185
4 mars 90 89
5 boss 120 70
6 dock 20 19
EOF
