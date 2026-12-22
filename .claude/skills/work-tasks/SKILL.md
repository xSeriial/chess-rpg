---
name: work-tasks
description: Take one task from TASK.md through issue, code, review and pull request, then stop. Continues an unfinished task first. Use when the user asks to work on the tasks, on the next task, or to continue.
---

One session handles one task, so each task starts with a fresh context. GitHub and git hold the state, not your memory.

1. **Find the state** and continue at the matching step:
   | State | Next |
   |---|---|
   | A pull request to `develop` is open | Fix its CI or comments, then step 6 |
   | An issue branch with unmerged work exists | Continue it at step 3 |
   | Neither | Step 2 |
2. **Pick** the first `- [ ]` item in `TASK.md` on a fresh `origin/develop`. Run `start-issue` with it.
   - No item left? Tell the user and stop.
   - Too big for one reviewable pull request? Split it into several items in `TASK.md` first and take the first one. That edit is part of this branch.
   - Needs a decision only the user can make? Ask, and do not guess.
3. **Build** it with tests. Commit atomically with the `commit` skill.
4. **Tick** the item in `TASK.md` as `- [x] ... (#N)`, on the same branch.
5. **Finish** with the `finish-issue` skill.
6. **Stay with the pull request** until it is merged. Fix failing CI and review comments. Step 6 of `finish-issue` decides who merges.
7. **Stop after the merge.** Run `git fetch origin`, `git switch --detach origin/develop` and delete the local branch. Name the next open item. Tell the user to start a new session with `/work-tasks` for it. Do not start it here, unless the user asks for it in this session.

Do not add new tasks on your own. Suggest them to the user.
