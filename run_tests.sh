#!/usr/bin/env bash
# Run the GUT tests headless.
#   ./run_tests.sh                     all tests
#   ./run_tests.sh test/test_foo.gd    only the given test files
# Fails on failing tests, on scripts that do not load, and when nothing ran.
set -uo pipefail
cd "$(dirname "$0")" || exit 1

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

# Registers new class_name scripts and imports new assets.
if ! godot --headless --import >"$log" 2>&1; then
	cat "$log"
	echo "run_tests: project import failed" >&2
	exit 1
fi

if [ $# -gt 0 ]; then
	args=()
	for file in "$@"; do
		args+=("-gtest=res://${file#./}")
	done
else
	args=(-gdir=res://test -ginclude_subdirs)
fi

godot --headless -s addons/gut/gut_cmdln.gd "${args[@]}" -gexit -gdisable_colors 2>&1 | tee "$log"
status=${PIPESTATUS[0]}

# GUT exits 0 in these cases although tests were skipped.
if grep -qE 'Ignoring script|could not be loaded|Nothing was run|Parse Error' "$log"; then
	echo "run_tests: some test files did not load or no tests ran" >&2
	exit 1
fi
exit "$status"
