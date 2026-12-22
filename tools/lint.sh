#!/usr/bin/env bash
# Check format and lint of GDScript files. Default: all files except addons/.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

files=("$@")
if [ $# -eq 0 ]; then
	while IFS= read -r file; do
		[ -f "$file" ] && files+=("$file")
	done < <(git ls-files --cached --others --exclude-standard '*.gd' ':!addons/')
fi
[ ${#files[@]} -eq 0 ] && exit 0

if ! command -v gdlint >/dev/null; then
	echo "lint: gdlint is missing, run: pip install gdtoolkit==4.8.0" >&2
	exit 1
fi

status=0
gdformat --check "${files[@]}" || status=1
gdlint "${files[@]}" || status=1
exit $status
