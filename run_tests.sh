#!/usr/bin/env bash
# Run GUT headless. Usage: ./run_tests.sh [extra gut args]
set -e
cd "$(dirname "$0")"
godot --headless --import >/dev/null 2>&1 || true
exec godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit "$@"
