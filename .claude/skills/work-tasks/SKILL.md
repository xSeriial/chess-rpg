---
name: work-tasks
description: Work through TASK.md in a loop, one issue and pull request at a time, until all tasks are done. Use when the user asks to work on the tasks, continue, or start the loop.
---

GitHub and git hold the state, not your memory. Start every round here, also after a merge or in a new session.

1. **Find the state** and continue at the matching step:
   | State | Next |
   |---|---|
   | A pull request to `develop` is open | Fix its CI or comments. If it is green, merge it when `allow_agent_merge` is `true`, else stop and wait for the user |
   | An issue branch with unmerged work exists | Continue it at step 3 |
   | Neither | Step 2 |
2. **Pick** the first `- [ ]` item in `TASK.md` on a fresh `origin/develop`. Run `start-issue` with it.
   - Too big for one reviewable pull request? Split it into several items in `TASK.md` first and take the first one. That edit is part of this branch.
   - Needs a decision only the user can make? Ask, and do not guess.
3. **Build** it with tests. Commit atomically with the `commit` skill.
4. **Tick** the item in `TASK.md` as `- [x] ... (#N)`, on the same branch.
5. **Finish** with the `finish-issue` skill.
6. **Merge.** `finish-issue` step 6 decides who merges. Never start the next task while a pull request is open. After the merge, delete the local branch and go back to step 1.

Stop when no `- [ ]` item is left, and tell the user.
Do not add new tasks on your own. Suggest them to the user.
