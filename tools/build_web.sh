#!/usr/bin/env bash
# Export the web version to build/web/. Needs the export templates of Godot.
# To play it: python3 -m http.server -d build/web, then open http://localhost:8000
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf build/web
mkdir -p build/web
godot --headless --import >/dev/null 2>&1
godot --headless --export-release Web build/web/index.html
cp assets/fonts/press_start_2p.ttf assets/fonts/OFL.txt build/web/
# Godot can report success although a file is missing.
for file in index.html index.js index.wasm index.pck index.service.worker.js; do
	[ -s "build/web/$file" ] || { echo "build_web: $file was not written" >&2; exit 1; }
done
tools/patch_service_worker.py build/web/index.service.worker.js
