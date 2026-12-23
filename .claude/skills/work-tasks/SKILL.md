---
name: work-tasks
description: Take the next GitHub issue through code, review and pull request, then stop. Continues unfinished work first. Use when the user asks to work on the tasks, on the next task, or to continue.
---

One session handles one task, so each task starts with a fresh context. GitHub and git hold the state, not your memory.

1. **Find the state** and continue at the matching step:
   | State | Next |
   |---|---|
   | A pull request to `develop` is open | Step 5 |
   | An issue branch without a merged pull request exists | Continue it at step 3 |
   | Neither | Step 2 |
2. **Pick** the issue that `tools/next_issue.py` prints, and run `start-issue` with its number. It also fills in issues that are only a few words.
   - `none`? Tell the user and stop.
   - Too big for one reviewable pull request? Keep the first part in this issue. Create an issue for each further part, link them, and give them the same milestone and the label `next`, so they follow directly.
   - Needs a decision only the user can make? Ask, and do not guess.
3. **Build** it with tests. Commit atomically with the `commit` skill.
4. **Finish** with the `finish-issue` skill. It ends with the open pull request, and so does the task. Do not watch it and do not start the next issue. Tell the user to merge it and to start a new session with `/work-tasks` for the next one.
5. **Continue an open pull request.** Look at its CI, comments and conflicts once.
   - Something to fix? Fix it with new commits, review and push as in `finish-issue`, update title and body if the change grew, and stop.
   - CI still running? Tell the user and stop.
   - All green? Read `allow_agent_merge` in `.claude/workflow.json`. `false`: never merge, ask the user to do it and stop. `true`: squash merge it and stop.

Apart from splitting, do not add new issues on your own. Suggest them to the user.
