#!/usr/bin/env bash
# Render a scene to a 240x160 PNG, also without a display.
#   tools/screenshot.sh src/ui/title_screen.tscn /tmp/title.png
set -euo pipefail
if [ $# -ne 2 ]; then
	echo "usage: $0 <scene> <out.png>" >&2
	exit 2
fi
scene="${1#res://}"
out="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
cd "$(dirname "$0")/.."
rm -f "$out"

display=()
[ "$(uname)" != Linux ] || [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || display=(xvfb-run -a)

godot --headless --import >/dev/null 2>&1
"${display[@]}" godot --rendering-driver opengl3 --audio-driver Dummy \
	--script res://tools/screenshot.gd -- "res://${scene#./}" "$out"
[ -s "$out" ] || { echo "screenshot: no image was written" >&2; exit 1; }
