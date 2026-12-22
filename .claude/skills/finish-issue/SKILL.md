---
name: finish-issue
description: Test, review and open the pull request for the current issue branch. Use when the work on an issue is done.
---

1. **Check.** Everything is committed (see the `commit` skill). Run `./run_tests.sh` and `tools/lint.sh`. Run `git fetch origin develop`. If it moved, merge it into the branch.
2. **Review.** Run the `gba-godot-reviewer` agent on the branch.
   - `CHANGES REQUIRED`: fix every MUST FIX item in its own commit, then review again.
   - Fix lints when it is quick.
   - After 3 rounds without a PASS, stop and show the user the open items.
3. **Push:** `git push -u origin "$(git branch --show-current)"`
4. **Pull request** to `develop`, unless one is already open for this branch:
   `gh api repos/{owner}/{repo}/pulls -f base=develop -f head=... -f title=... -f body=...`
   - Title: the reviewer's squash title, unchanged.
   - Body: follow `.github/pull_request_template.md`. Use the reviewer's squash summary and `Closes #N`.
   - GitHub uses title and body as the squash commit, so keep both clean.
5. **Watch.** Subscribe to the pull request if the tool exists. Fix failing CI and review comments with new commits, and update title and body if the change grew.
6. **Merge.** Read `allow_agent_merge` in `.claude/workflow.json`.
   - `false`: never merge. Give the user the link and the squash title, then wait for the merge.
   - `true`: squash merge once the review passed and `lint`, `test` and `policy` are green.
