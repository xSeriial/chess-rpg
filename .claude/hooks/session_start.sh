#!/usr/bin/env bash
# Prepare the checkout and tell Claude where the work stands.
cd "$CLAUDE_PROJECT_DIR" || exit 0

git config core.hooksPath .githooks

if ! command -v gdlint >/dev/null; then
	if [ "${CLAUDE_CODE_REMOTE:-}" = "true" ]; then
		pip install -q gdtoolkit==4.8.0 >/dev/null 2>&1 || echo "WARNING: installing gdtoolkit failed, linting will not work."
	else
		echo "WARNING: gdlint is missing. Install it with: pip install gdtoolkit==4.8.0"
	fi
fi
command -v godot >/dev/null || echo "WARNING: godot is missing, tests will not run."

branch="$(git branch --show-current)"
echo "Current branch: ${branch:-detached HEAD}"
if ! python3 tools/branch_policy.py branch "$branch" 2>/dev/null; then
	echo "Edits are blocked here. Use the start-issue skill to create an issue and its branch first."
fi
next="$(grep -m1 -E '^- \[ \] ' TASK.md 2>/dev/null)"
echo "Next open item in TASK.md: ${next:-none}"
exit 0
