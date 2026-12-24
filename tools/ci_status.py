#!/usr/bin/env python3
"""Tell whether CI passed for the newest commit of a pull request.

  ci_status.py <number>           print the state now
  ci_status.py <number> --wait    wait until CI is done, at most 25 minutes

Prints 'passed <commit>' (exit code 0), 'failed: <checks>' (1) or 'running' (2).
"""

import json
import re
import subprocess
import sys
import time

from branch_policy import repository

# Without these, CI has not started or did not run completely.
REQUIRED = ("lint", "test", "web", "policy")
EXIT_CODES = {"passed": 0, "failed": 1, "running": 2}
WAIT_SECONDS = 25 * 60
PAUSE_SECONDS = 20


def ci_state(runs):
    """Returns 'passed', 'failed' or 'running', and the names of the failed checks."""
    latest = {}
    for run in sorted(runs, key=lambda run: run["id"]):
        # A check that ran again counts with its newest run.
        latest[run["name"]] = run
    if any(name not in latest for name in REQUIRED):
        return "running", []
    if any(run["status"] != "completed" for run in latest.values()):
        return "running", []
    failed = [
        name for name, run in latest.items()
        if run["conclusion"] != "success"
        and (name in REQUIRED or run["conclusion"] not in ("skipped", "neutral"))
    ]
    return ("failed" if failed else "passed"), sorted(failed)


def api(path):
    result = subprocess.run(
        ["gh", "api", f"repos/{repository()}/{path}"],
        capture_output=True, text=True, timeout=30, check=True,
    )
    return json.loads(result.stdout)


def read_state(number):
    commit = api(f"pulls/{number}")["head"]["sha"]
    state, failed = ci_state(api(f"commits/{commit}/check-runs?per_page=100")["check_runs"])
    return state, {"passed": f"passed {commit}", "failed": f"failed: {', '.join(failed)}"}.get(state, state)


def main(argv):
    if len(argv) < 2 or not argv[1].isdigit() or argv[2:] not in ([], ["--wait"]):
        print(__doc__, file=sys.stderr)
        return 64
    deadline = time.monotonic() + (WAIT_SECONDS if argv[2:] else 0)
    while True:
        try:
            state, message = read_state(argv[1])
        except subprocess.CalledProcessError as error:
            if re.search(r"HTTP 404", error.stderr or ""):
                print(f"ci_status: there is no pull request #{argv[1]}", file=sys.stderr)
                return 64
            state, message = "running", f"running (could not read GitHub: {error})"
        except (OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
            # GitHub may answer again later. Never report this as passed.
            state, message = "running", f"running (could not read GitHub: {error})"
        if state != "running" or time.monotonic() >= deadline:
            print(message)
            return EXIT_CODES[state]
        time.sleep(PAUSE_SECONDS)


if __name__ == "__main__":
    sys.exit(main(sys.argv))
