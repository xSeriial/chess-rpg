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
MERGE_URL_RE = re.compile(r"/pulls/[^/\s]+/(merge|ccr/auto_merge)\b|/merges\b")
REF_URL_RE = re.compile(r"/git/refs/heads/(main|develop)\b")
METHOD_RE = re.compile(r"(?:^|\s)(?:-[a-zA-Z]*X|--method|--request)[= ]?(\w+)")
# Options that make gh and curl send a write request when no method is given.
WRITE_FLAGS = {
    "gh": re.compile(r"-[fF]|--(field|raw-field|input)\b"),
    "curl": re.compile(r"-[dFT]|--(data|form|json|upload-file)"),
}
SWITCH_WRITE_RE = re.compile(r">\s*['\"]?[^\s;&|]*\.claude/workflow\.json")
SWITCH = "Only the user changes .claude/workflow.json."
SHELLS = ("bash", "sh", "zsh")
# Words that can stand in front of the real command.
PREFIXES = (
    "env", "sudo", "command", "time", "exec", "nohup", "timeout",
    "if", "then", "elif", "else", "while", "until", "do", "!", "{",
)
GH_VALUE_OPTIONS = (
    "-R", "--repo", "-X", "--method", "-f", "--raw-field", "-F", "--field",
    "-H", "--header", "--input", "-q", "--jq", "-t", "--template", "--hostname",
)


def merge_allowed():
    try:
        with open(os.path.join(ROOT, ".claude", "workflow.json"), encoding="utf-8") as file:
            return json.load(file).get("allow_agent_merge") is True
    except (OSError, ValueError):
        return False


def split_commands(text):
    """Split shell text into argument lists, one per simple command."""
    lexer = shlex.shlex(text, posix=True, punctuation_chars=";&|()\n")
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


def strip_prefixes(args):
    while args:
        if re.fullmatch(r"\w+=.*", args[0], re.S):
            args = args[1:]
        elif args[0] in PREFIXES:
            is_timeout = args[0] == "timeout"
            args = args[1:]
            while is_timeout and args and re.fullmatch(r"-.*|[\d.]+[smhd]?", args[0]):
                args = args[1:]
        else:
            break
    return args


def skips_hooks(option):
    """True for -n, also inside a cluster such as -anm. Text after -m, -F, -C, -c is a value."""
    if not re.match(r"-[a-zA-Z]", option):
        return False
    return "n" in re.split(r"[mFCctuS]", option[1:])[0]


def changes_hooks_path(options):
    options = [o for o in options if not re.match(r"\d*[<>]", o)]
    names = [o.lower() for o in options]
    if "core.hookspath" not in names:
        return False
    if any("unset" in n for n in names):
        return True
    value = options[names.index("core.hookspath") + 1:]
    return bool(value) and value != [".githooks"]


def check_git(args):
    # Skip options before the subcommand, such as -C <dir>.
    rest = list(args)
    while rest and rest[0].startswith("-"):
        if rest[0] == "-c" and "".join(rest[1:2]).lower().startswith("core.hookspath"):
            return HOOKS
        rest = rest[2:] if rest[0] in ("-C", "-c") else rest[1:]
    if not rest:
        return None
    subcommand, options = rest[0], rest[1:]
    if subcommand == "config" and changes_hooks_path(options):
        return HOOKS
    if subcommand in ("commit", "push", "merge") and "--no-verify" in options:
        return HOOKS
    if subcommand == "commit" and any(skips_hooks(o) for o in options):
        return HOOKS
    if subcommand == "push":
        if "--all" in options or "--mirror" in options:
            return PROTECTED
        for option in options:
            target = option.lstrip("+").split(":")[-1].removeprefix("refs/heads/")
            if target in ("main", "develop"):
                return PROTECTED
    return None


def positionals(args):
    found, skip = [], False
    for arg in args:
        if skip:
            skip = False
        elif arg in GH_VALUE_OPTIONS:
            skip = True
        elif not arg.startswith("-"):
            found.append(arg)
    return found


def is_write(name, args):
    method = METHOD_RE.search(" ".join(a for a in args if "\n" not in a))
    if method:
        return method.group(1).upper() not in ("GET", "HEAD")
    return any(WRITE_FLAGS[name].match(a) for a in args)


def check_api(name, args, urls):
    if not is_write(name, args):
        return None
    if any(MERGE_URL_RE.search(u) for u in urls) and not merge_allowed():
        return MERGE
    if any(REF_URL_RE.search(u) for u in urls):
        return PROTECTED
    if any("/contents/" in u for u in urls):
        branches = re.findall(r"\bbranch[\"']?\s*[=:]\s*[\"']?([^\s\"',}]+)", "\n".join(args))
        # Without a branch GitHub writes to the default branch.
        if not branches or any(b in ("main", "develop") for b in branches):
            return PROTECTED
    return None


def check_command(text):
    text = HEREDOC_RE.sub(r"\1", text.replace("\\\n", " "))
    if SWITCH_WRITE_RE.search(text):
        return SWITCH
    try:
        commands = split_commands(text)
    except ValueError:
        # Unbalanced quotes, for example in a comment: check line by line.
        commands = [line.split() for line in text.splitlines() if line.split()]
    for args in commands:
        args = strip_prefixes(args)
        if not args:
            continue
        problem = check_simple(os.path.basename(args[0]), args[1:])
        if problem:
            return problem
    return None


def check_simple(name, args):
    if name == "git":
        return check_git(args)
    if name == "gh":
        words = positionals(args)
        if words[:2] == ["pr", "merge"]:
            return None if merge_allowed() else MERGE
        return check_api(name, args, words)
    if name == "curl":
        return check_api(name, args, [a for a in args if a.startswith("http")])
    if name in SHELLS:
        for index, arg in enumerate(args[:-1]):
            if re.fullmatch(r"-[a-z]*c", arg):
                return check_command(args[index + 1])
    edits = name in ("tee", "mv", "rm") or (
        name in ("sed", "perl") and any(re.match(r"-[a-zA-Z]*i|--in-place", a) for a in args)
    )
    if edits and any(a.endswith(".claude/workflow.json") for a in args):
        return SWITCH
    if name == "cp" and args and args[-1].endswith(".claude/workflow.json"):
        return SWITCH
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
