#!/usr/bin/env python3
"""PostToolUse: format, lint and test after an edit. Problems go back to Claude."""

import glob
import json
import os
import shutil
import subprocess
import sys

ROOT = os.path.realpath(os.path.join(os.path.dirname(__file__), "..", ".."))
SCENE_FILES = (".tscn", ".tres")
OUTPUT_LINES = 40


def run(*command):
    result = subprocess.run(
        command, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False
    )
    return result.returncode, result.stdout


def fail(title, output):
    tail = "\n".join(output.strip().splitlines()[-OUTPUT_LINES:])
    print(f"{title}\n{tail}", file=sys.stderr)
    sys.exit(2)


def tests_for(path):
    """Test files that belong to a file. An empty list means: run all tests."""
    name = os.path.basename(path)
    if path.startswith("test/") and name.startswith("test_"):
        return [path]
    if not path.endswith(".gd"):
        return []
    found = glob.glob(f"test/**/test_{name}", root_dir=ROOT, recursive=True)
    return sorted(found)


def main():
    path = json.load(sys.stdin).get("tool_input", {}).get("file_path", "")
    path = os.path.relpath(os.path.realpath(path), ROOT)
    if path.startswith(("..", "addons/", ".claude/")) or not os.path.exists(os.path.join(ROOT, path)):
        return
    is_script = path.endswith(".gd")
    if not is_script and not path.endswith(SCENE_FILES) and path != "project.godot":
        return

    reformatted = False
    if is_script and shutil.which("gdlint"):
        with open(os.path.join(ROOT, path), "rb") as file:
            before = file.read()
        code, output = run("gdformat", path)
        if code:
            fail(f"gdformat could not parse {path}:", output)
        with open(os.path.join(ROOT, path), "rb") as file:
            reformatted = file.read() != before
        code, output = run("gdlint", path)
        if code:
            fail(f"gdlint found problems in {path}:", output)

    if shutil.which("godot"):
        code, output = run("./run_tests.sh", *tests_for(path))
        if code:
            fail(f"Tests fail after the edit of {path}:", output)

    if reformatted:
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PostToolUse",
            "additionalContext": f"gdformat reformatted {path}. Read it again before the next edit.",
        }}))


if __name__ == "__main__":
    main()
