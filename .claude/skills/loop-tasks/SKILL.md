---
name: loop-tasks
description: Work through the open GitHub issues one after the other, and merge each pull request when all checks passed. Use only when the user asks to loop over the tasks or to work on several tasks without stops. For a single task use work-tasks.
---

One session handles issue after issue until a stop condition below is met. GitHub and git hold the state, not your memory: read it again in every round.

1. **Check the switch.** Read `allow_agent_merge` in `.claude/workflow.json`. `false`: tell the user that this skill needs `true`, that only they can change it, and that `work-tasks` works without it. Stop. Never change the file yourself.
2. **Find the state** and continue at the matching step:
   | State | Next |
   |---|---|
   | A pull request to `develop` from an issue branch of this repository is open | Resolve conflicts with `develop` first, because CI does not start with them. Review it again if you do not know of a PASS. Then step 5 |
   | Any other pull request to `develop` is open, also every one from a fork | Stop |
   | An issue branch without a merged pull request exists | Step 4 |
   | Neither | Step 3 |
3. **Pick** the issue that `tools/next_issue.py` prints, and run `start-issue` with its number. `none`: stop. Split an issue that is too big as in step 2 of `work-tasks`.
4. **Build** it with tests, commit with the `commit` skill, and run `finish-issue`. Do not stop where `finish-issue` ends.
5. **Wait for CI.** Run `tools/ci_status.py <pull request> --wait` in the background and continue when it ends.
   - `failed`: read the log, fix the cause with new commits, review and push as in `finish-issue`, and wait again.
   - `running`: CI took longer than 25 minutes. Stop.
   - `passed <commit>`: go on.
6. **Merge.** Only when all of this is true:
   - `tools/ci_status.py` printed `passed <commit>`, and the reviewer gave a PASS for the last change of the code.
   - No comment or review of the user is open. Handle these first, then go back to step 5.
   - The branch is up to date with `develop`. Otherwise merge `origin/develop` into it, push and go back to step 5.

   Squash merge exactly the commit that passed:
   ```bash
   gh api -X PUT repos/{owner}/{repo}/pulls/N/merge -f merge_method=squash -f sha=<commit>
   ```
   If GitHub refuses, find out why. Do not work around it.
7. **Report** the merged pull request in one line, and go back to step 1.

## Stop
Stop and tell the user why, what is merged and what is open, when:
- no issue is left
- an open pull request does not belong to an issue branch
- an issue needs a decision that only the user can make. Do not guess, and do not skip it: later issues can build on it
- CI fails 3 times on the same pull request, or the reviewer gives no PASS after 3 rounds
- the user says so

Never merge a pull request from a fork, and never merge to `main`. Releases stay with the user. Do not add new issues on your own, apart from splitting. Suggest them at the end.
