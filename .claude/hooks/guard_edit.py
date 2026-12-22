#!/usr/bin/env python3
"""PreToolUse: only allow edits on a branch that belongs to an open issue."""

import json
import os
import sys
import time

ROOT = os.path.realpath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import branch_policy as policy  # noqa: E402

CACHE_SECONDS = 600


def decide(decision, reason):
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": decision,
        "permissionDecisionReason": reason,
    }}))
    sys.exit(0)


def git_common_dir(directory):
    return policy.git("rev-parse", "--path-format=absolute", "--git-common-dir", cwd=directory)


def issue_problem(number, directory):
    """Like policy.issue_error, but remembers open issues for a while."""
    marker = os.path.join(git_common_dir(directory), f"open_issue_{number}")
    if os.path.exists(marker) and time.time() - os.path.getmtime(marker) < CACHE_SECONDS:
        return None
    state = policy.issue_state(number, cwd=directory)
    if state == "open":
        with open(marker, "w", encoding="utf-8"):
            pass
    return policy.issue_error(number, state)


def main():
    tool_input = json.load(sys.stdin).get("tool_input", {})
    path = tool_input.get("file_path") or tool_input.get("notebook_path")
    if not path:
        return
    path = os.path.realpath(path)

    directory = os.path.dirname(path)
    while not os.path.isdir(directory):
        directory = os.path.dirname(directory)
    # Files outside this repository and its worktrees are not our business.
    if not git_common_dir(directory) or git_common_dir(directory) != git_common_dir(ROOT):
        return

    branch = policy.current_branch(directory)
    error = policy.branch_error(branch) or issue_problem(policy.branch_issue(branch), directory)
    if error:
        decide("deny", f"{error} Use the start-issue skill.")
    if path.endswith(os.path.join(".claude", "workflow.json")):
        decide("ask", "This file decides whether Claude may merge. Only the user changes it.")


if __name__ == "__main__":
    main()
