---
name: commit
description: Commit work on an issue branch as atomic commits. Use whenever there are changes to commit in this repository.
---

1. Read `git status` and `git diff`. Group the changes into logical units.
2. Commit each unit on its own:
   - One reason to change per commit. If the subject needs "and", split it.
   - A feature and its tests belong in the same commit.
   - Refactoring, formatting and asset changes get their own commits.
   - The project must load and pass its tests at every commit.
   - Stage by path, or with `git apply --cached` for parts of a file. Do not use `git add -A` for mixed work.
3. Subject: `type(scope): subject (#issue)`, imperative, at most 80 characters. The scope is optional.
   Add a body only when the reason is not obvious.
4. If a git hook rejects the commit, fix the cause. Never skip the hook.

Commit as soon as a unit is done, not once at the end.
