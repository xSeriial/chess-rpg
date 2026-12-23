#!/usr/bin/env bash
# Search for keys and passwords with gitleaks.
#   tools/scan_secrets.sh staged          the staged changes, skipped without gitleaks
#   tools/scan_secrets.sh <base>..<head>  all commits of a range, also ones that were undone later
set -euo pipefail
[ $# -eq 1 ] || { echo "usage: $0 staged|<base>..<head>" >&2; exit 2; }

if ! command -v gitleaks >/dev/null; then
	if [ "$1" = staged ]; then
		echo "scan_secrets: gitleaks is missing, the commit is not scanned for secrets. See README.md." >&2
		exit 0
	fi
	echo "scan_secrets: gitleaks is missing" >&2
	exit 1
fi

if [ "$1" = staged ]; then
	scope=(--pre-commit --staged)
else
	# gitleaks reports success for a range that does not exist.
	git rev-list "$1" -- >/dev/null
	# With -m, changes made in merge commits are seen too.
	scope=(--log-opts="-m $1")
fi
if ! gitleaks git --no-banner --redact --verbose --log-level=error --ignore-gitleaks-allow "${scope[@]}" >&2; then
	echo "scan_secrets: secret found. Remove it. A real one that was pushed must be replaced." >&2
	exit 1
fi
