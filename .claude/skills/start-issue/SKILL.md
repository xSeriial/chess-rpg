---
name: start-issue
description: Create or complete a GitHub issue and create its branch before any change to this repository. Use at the start of every feature, fix, doc or chore, and whenever the edit hook blocks because there is no issue branch.
argument-hint: "<task description or existing issue number>"
---

Start work on: $ARGUMENTS

1. **Check the state.** `git status` must be clean. If an unmerged pull request is open, tell the user and stop.
2. **Find the issue.** If a number was given, use that issue. Otherwise look for an open issue for the same task, and create one only if there is none:
   `gh api repos/{owner}/{repo}/issues -f title=... -f body=... -f 'labels[]=...'`
   `gh issue` and `gh pr` do not work in cloud sessions. Always use `gh api`.
3. **Fill in the issue.** The user may write only a few words. Complete it yourself with `gh api -X PATCH repos/{owner}/{repo}/issues/N`:
   - Read the user's comments and images on the issue, `docs/GAME_DESIGN.md` and the code it touches.
   - Title: short and imperative. Fix it if it is only a note.
   - Body: the format below. Keep the user's text word for word at the top.
   - Label: add `enhancement`, `bug` or `documentation`, and keep the others. Set a fitting milestone if there is none.
   - Details the user left open: choose what fits a GBA game best and list it under Assumptions. Ask only when a wrong guess would cost a lot of work.
   - An issue that is already complete stays as it is.
4. **Branch.** `type/issue-name`:
   ```bash
   git fetch origin develop
   git switch --no-track -c feat/12-grid-movement origin/develop
   ```
   - Type: `feat`, `fix`, `docs`, `chore`, `refactor`, `test`, `ci`, `perf`, `style` or `build`.
   - Name: lowercase words with hyphens, at most five.
   - This also replaces a `claude/...` branch that a cloud session starts on.
5. Report the issue link, the branch name and the assumptions in a few lines.

## Issue format
```markdown
> The user's original text

## Goal
What is different afterwards, and why. One or two sentences.

## Acceptance criteria
- [ ] Something that can be tested or seen
- [ ] Tests cover the new behaviour

## Assumptions
- What you decided yourself
```
Leave out the quote if you created the issue yourself, and Assumptions if there are none.
