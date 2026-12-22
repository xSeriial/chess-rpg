#!/usr/bin/env python3
"""PreToolUse: block merging, pushing to protected branches and skipping git hooks.

This matches command text, so it catches mistakes, not every possible spelling.
"""

import json
import os
import re
import shlex
import sys

ROOT = os.path.realpath(os.path.join(os.path.dirname(__file__), "..", ".."))
MERGE = "Merging is done by the user (allow_agent_merge is false in .claude/workflow.json)."
PROTECTED = "main and develop only change through pull requests."
HOOKS = "The git hooks must not be skipped or disabled. Fix what they report."

HEREDOC_RE = re.compile(r"(<<-?\s*(['\"]?)(\w+)\2[^\n]*)\n.*?\n\s*\3(?=\s|\)|$)", re.S)
MERGE_URL_RE = re.compile(r"/pulls/\d+/(merge|ccr/auto_merge)\b|/merges\b")
REF_URL_RE = re.compile(r"/git/refs/heads/(main|develop)\b")
WRITE_FLAG_RE = re.compile(r"-[fFdX].*|--(field|raw-field|method|input|data|request)\b.*")
SHELLS = ("bash", "sh", "zsh")


def merge_allowed():
    try:
        with open(os.path.join(ROOT, ".claude", "workflow.json"), encoding="utf-8") as file:
            return json.load(file).get("allow_agent_merge") is True
    except (OSError, ValueError):
        return False


def split_commands(text):
    """Split shell text into argument lists, one per simple command."""
    lexer = shlex.shlex(HEREDOC_RE.sub(r"\1", text), posix=True, punctuation_chars=";&|()\n")
    lexer.whitespace = " \t\r"
    lexer.whitespace_split = True
    lexer.commenters = ""
    commands = [[]]
    for token in lexer:
        if token and set(token) <= set(";&|()\n"):
            commands.append([])
        else:
            commands[-1].append(token)
    return [c for c in commands if c]


def check_git(args):
    if any(a.lower().startswith("core.hookspath") for a in args):
        reading = "--get" in args or args[-1].lower() == "core.hookspath"
        if not reading and args[-2:] != ["core.hooksPath", ".githooks"]:
            return HOOKS
    # Skip options before the subcommand, such as -C <dir>.
    rest = list(args)
    while rest and rest[0].startswith("-"):
        rest = rest[2:] if rest[0] in ("-C", "-c") else rest[1:]
    if not rest:
        return None
    subcommand, options = rest[0], rest[1:]
    if subcommand in ("commit", "push", "merge") and "--no-verify" in options:
        return HOOKS
    if subcommand == "commit" and any(re.fullmatch(r"-[aqsv]*n[aqsvm]*", o) for o in options):
        return HOOKS
    if subcommand == "push":
        if "--all" in options or "--mirror" in options:
            return PROTECTED
        for option in options:
            target = option.lstrip("+").split(":")[-1].removeprefix("refs/heads/")
            if target in ("main", "develop"):
                return PROTECTED
    return None


def check_api(args):
    if not any(WRITE_FLAG_RE.fullmatch(a) for a in args):
        return None
    if any(MERGE_URL_RE.search(a) for a in args) and not merge_allowed():
        return MERGE
    if any(REF_URL_RE.search(a) for a in args):
        return PROTECTED
    return None


def check_command(text):
    try:
        commands = split_commands(text)
    except ValueError:
        # Unbalanced quotes, for example in a comment: check line by line.
        commands = [line.split() for line in text.splitlines() if line.split()]
    for args in commands:
        while args and (re.fullmatch(r"\w+=.*", args[0], re.S) or args[0] in ("env", "sudo", "command", "time")):
            args = args[1:]
        if not args:
            continue
        name = os.path.basename(args[0])
        problem = None
        if name == "git":
            problem = check_git(args[1:])
        elif name == "gh" and args[1:3] == ["pr", "merge"]:
            problem = None if merge_allowed() else MERGE
        elif name in ("gh", "curl"):
            problem = check_api(args[1:])
        elif name in SHELLS and "-c" in args[:-1]:
            problem = check_command(args[args.index("-c") + 1])
        if problem:
            return problem
    return None


def main():
    data = json.load(sys.stdin)
    if data.get("tool_name", "").startswith("mcp__"):
        is_merge = re.search(r"merge_pull_request|auto_?merge", data["tool_name"])
        problem = MERGE if is_merge and not merge_allowed() else None
    else:
        problem = check_command(data.get("tool_input", {}).get("command", ""))
    if problem:
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": problem,
        }}))


if __name__ == "__main__":
    main()
