#!/usr/bin/env bash
# Run the GUT tests headless.
#   ./run_tests.sh                     all tests
#   ./run_tests.sh test/test_foo.gd    only the given test files
# Fails on failing tests, on scripts that do not load, and when nothing ran.
set -uo pipefail
cd "$(dirname "$0")" || exit 1

# GUT silently skips files it does not recognise as tests.
bad=0
while IFS= read -r file; do
	if [[ "$(basename "$file")" != test_* ]]; then
		grep -q '^extends GutTest' "$file" && ! grep -q '^@abstract' "$file" && { echo "run_tests: $file must be named test_*.gd" >&2; bad=1; }
	elif ! grep -qE '^\s*func test_' "$file"; then
		echo "run_tests: $file has no test functions" >&2
		bad=1
	fi
done < <(find test -name '*.gd')
for file in "$@"; do
	[ -f "$file" ] || { echo "run_tests: $file does not exist" >&2; bad=1; }
done
[ "$bad" -eq 0 ] || exit 1

# An endless loop in a test must not hang the hooks.
limit=()
command -v timeout >/dev/null && limit=(timeout 120)

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

# Registers new class_name scripts and imports new assets.
if ! "${limit[@]}" godot --headless --import >"$log" 2>&1; then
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

"${limit[@]}" godot --headless --language en -s addons/gut/gut_cmdln.gd "${args[@]}" -gexit -gdisable_colors 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
[ "$status" -eq 124 ] && echo "run_tests: time limit reached" >&2

# GUT exits 0 in these cases although tests were skipped.
if grep -qE 'Ignoring script|could not be loaded|Nothing was run|Parse Error' "$log"; then
	echo "run_tests: some test files did not load or no tests ran" >&2
	exit 1
fi
exit "$status"
