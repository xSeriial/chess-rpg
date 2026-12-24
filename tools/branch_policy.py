#!/usr/bin/env python3
"""Workflow rules for branches, commits and pull requests.

The Claude hooks, the git hooks and CI all use this file, so the rules exist once.

  branch_policy.py branch [name]        check a branch name (default: current branch)
  branch_policy.py commit-msg <file>    check a commit message
  branch_policy.py staged-files         check that no secret files are staged
  branch_policy.py tests <base-ref>     check that game code changes come with tests
  branch_policy.py pr                   check a pull request (CI, reads the environment)
"""

import fnmatch
import json
import os
import re
import subprocess
import sys

TYPES = "feat|fix|docs|chore|refactor|test|ci|perf|style|build"
PROTECTED = ("main", "develop")
BRANCH_RE = re.compile(rf"({TYPES})/(\d+)-[a-z0-9]+(-[a-z0-9]+)*")
SUBJECT_RE = re.compile(rf"({TYPES})(\([a-z0-9_-]+\))?!?: \S.* \(#(\d+)\)")
MAX_SUBJECT = 80
NEEDS_TESTS = ("feat", "fix")
# Files that hold keys or passwords. .gitignore lists them too.
SECRET_FILES = (
    ".env", ".env.*", "*.pem", "*.key", "*.p8", "*.p12", "*.pfx", "*.keystore", "*.jks",
    "export_credentials.cfg",
)
# git diff option that leaves out deleted files.
KEPT = "--diff-filter=d"


def branch_error(name):
    if name in PROTECTED:
        return (
            f"'{name}' is protected. Create an issue first, then work on a branch "
            "like feat/12-grid-movement."
        )
    if not BRANCH_RE.fullmatch(name):
        return (
            f"Branch '{name}' must be named type/issue-name, for example "
            f"feat/12-grid-movement. Types: {TYPES.replace('|', ', ')}."
        )
    return None


def branch_issue(name):
    match = BRANCH_RE.fullmatch(name)
    return int(match.group(2)) if match else None


def subject_error(subject, issue=None):
    match = SUBJECT_RE.fullmatch(subject)
    if not match:
        return (
            f"'{subject}' must look like 'type(scope): subject (#issue)', "
            "for example 'feat(chess): add castling (#12)'."
        )
    if len(subject) > MAX_SUBJECT:
        return f"Subject has {len(subject)} characters, the limit is {MAX_SUBJECT}."
    if issue is not None and int(match.group(3)) != issue:
        return f"Subject names issue #{match.group(3)}, but the branch is for #{issue}."
    return None


def tests_error(branch, files):
    match = BRANCH_RE.fullmatch(branch)
    if not match or match.group(1) not in NEEDS_TESTS:
        return None
    has_code = any(f.startswith("src/") and f.endswith((".gd", ".tscn")) for f in files)
    has_tests = any(f.startswith("test/") and f.endswith(".gd") for f in files)
    if has_code and not has_tests:
        return "This branch changes code in src/ but no test in test/. Add tests."
    return None


def secret_files_error(files):
    found = [
        f for f in files
        if any(fnmatch.fnmatchcase(os.path.basename(f).lower(), p) for p in SECRET_FILES)
    ]
    if found:
        return f"Secret files must not be committed: {', '.join(found)}."
    return None


def git(*args, cwd=None):
    return subprocess.run(
        ["git", *args], cwd=cwd, capture_output=True, text=True, check=False
    ).stdout.strip()


def current_branch(cwd=None):
    """Name of the checked-out branch, also while a rebase has HEAD detached."""
    name = git("branch", "--show-current", cwd=cwd)
    if name:
        return name
    for state in ("rebase-merge", "rebase-apply"):
        path = git("rev-parse", "--path-format=absolute", "--git-path", f"{state}/head-name", cwd=cwd)
        if path and os.path.exists(path):
            with open(path, encoding="utf-8") as file:
                return file.read().strip().removeprefix("refs/heads/")
    return ""


def repository(cwd=None):
    """owner/name of the origin remote."""
    if os.environ.get("GITHUB_REPOSITORY"):
        return os.environ["GITHUB_REPOSITORY"]
    match = re.search(r"([^/:]+/[^/]+?)(\.git)?$", git("remote", "get-url", "origin", cwd=cwd))
    return match.group(1) if match else ""


def issue_state(number, cwd=None):
    """'open', 'closed', 'missing', or None when GitHub cannot be asked."""
    try:
        result = subprocess.run(
            ["gh", "api", f"repos/{repository(cwd)}/issues/{number}"],
            cwd=cwd, capture_output=True, text=True, timeout=15, check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        return None
    if result.returncode != 0:
        return "missing" if re.search(r"HTTP (404|410)", result.stderr) else None
    issue = json.loads(result.stdout)
    return "missing" if "pull_request" in issue else issue["state"]


def issue_error(number, state):
    if state == "missing":
        return f"Issue #{number} does not exist. Create the issue first."
    if state == "closed":
        return f"Issue #{number} is closed. Create a new issue for this work."
    return None


def changed_files(base, *options):
    return diff_names(*options, f"{base}...HEAD")


def diff_names(*options):
    # With -z git does not quote unusual names.
    return [f for f in git("diff", "--name-only", "-z", *options).split("\0") if f]


def pr_errors(base, head, title, files, same_repo, state_of=issue_state):
    if base == "main":
        ok = head == "develop" and same_repo
        return [] if ok else ["Pull requests to main must come from develop."]
    error = branch_error(head)
    if error:
        return [error]
    number = branch_issue(head)
    state = state_of(number)
    errors = [
        subject_error(title, number),
        issue_error(number, state),
        tests_error(head, files),
        secret_files_error(files),
    ]
    if state is None:
        errors.append(f"Could not read issue #{number} from GitHub.")
    return [e for e in errors if e]


def main(argv):
    command = argv[1] if len(argv) > 1 else ""
    if command == "branch":
        errors = [branch_error(argv[2] if len(argv) > 2 else current_branch())]
    elif command == "commit-msg":
        with open(argv[2], encoding="utf-8") as file:
            subject = file.readline().strip()
        generated = subject.startswith(("Merge ", "Revert ", "fixup! ", "squash! "))
        errors = [] if generated else [subject_error(subject, branch_issue(current_branch()))]
    elif command == "staged-files":
        errors = [secret_files_error(diff_names("--cached", KEPT))]
    elif command == "tests":
        errors = [tests_error(current_branch(), changed_files(argv[2], KEPT))]
    elif command == "pr":
        env = os.environ
        errors = pr_errors(
            env["BASE_REF"],
            env["HEAD_REF"],
            env["PR_TITLE"],
            changed_files(f"origin/{env['BASE_REF']}", KEPT),
            env["HEAD_REPO"] == env["GITHUB_REPOSITORY"],
        )
    else:
        print(__doc__, file=sys.stderr)
        return 2
    errors = [e for e in errors if e]
    for error in errors:
        print(f"policy: {error}", file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
