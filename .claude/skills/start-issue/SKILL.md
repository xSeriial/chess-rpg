---
name: start-issue
description: Create a GitHub issue and its branch before any change to this repository. Use at the start of every feature, fix, doc or chore, and whenever the edit hook blocks because there is no issue branch.
argument-hint: "<task description or existing issue number>"
---

Start work on: $ARGUMENTS

1. **Check the state.** `git status` must be clean. If an unmerged pull request is open, tell the user and stop.
2. **Issue.** If a number was given, read that issue. Otherwise look for an open issue for the same task, and create one only if there is none:
   `gh api repos/{owner}/{repo}/issues -f title=... -f body=... -f 'labels[]=...'`
   - Title: short and imperative.
   - Body: follow `.github/ISSUE_TEMPLATE/task.md`. Acceptance criteria must be testable. Include one for tests.
   - Label: `enhancement`, `bug` or `documentation`.
   - `gh issue` and `gh pr` do not work in cloud sessions. Always use `gh api`.
3. **Branch.** Quote the name because of the `#`:
   ```bash
   git fetch origin develop
   git switch --no-track -c 'feat/#12_grid_movement' origin/develop
   ```
   - Type: `feat`, `fix`, `docs`, `chore`, `refactor`, `test`, `ci`, `perf`, `style` or `build`.
   - Name: lowercase words with underscores, at most five.
   - This also replaces a `claude/...` branch that a cloud session starts on.
4. Report the issue link and the branch name in one line.
