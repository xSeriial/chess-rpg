---
name: work-tasks
description: Take the next GitHub issue through code, review and pull request, then stop. Continues unfinished work first. Use when the user asks to work on the tasks, on the next task, or to continue.
---

One session handles one task, so each task starts with a fresh context. GitHub and git hold the state, not your memory.

1. **Find the state** and continue at the matching step:
   | State | Next |
   |---|---|
   | A pull request to `develop` is open | Fix its CI or comments, then step 5 |
   | An issue branch with unmerged work exists | Continue it at step 3 |
   | Neither | Step 2 |
2. **Pick** the issue that `tools/next_issue.py` prints, and run `start-issue` with its number. It also fills in issues that are only a few words.
   - `none`? Tell the user and stop.
   - Too big for one reviewable pull request? Keep the first part in this issue. Create an issue for each further part, link them, and give them the same milestone and the label `next`, so they follow directly.
   - Needs a decision only the user can make? Ask, and do not guess.
3. **Build** it with tests. Commit atomically with the `commit` skill.
4. **Finish** with the `finish-issue` skill.
5. **Stay with the pull request** until it is merged. Fix failing CI and review comments. Step 6 of `finish-issue` decides who merges.
6. **Stop after the merge.** Run `git fetch origin`, `git switch --detach origin/develop` and delete the local branch. Name the issue that `tools/next_issue.py` prints now. Tell the user to start a new session with `/work-tasks` for it. Do not start it here, unless the user asks for it in this session.

Apart from splitting, do not add new issues on your own. Suggest them to the user.
