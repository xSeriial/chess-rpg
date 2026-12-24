# Chess RPG

A chess learning game in Godot 4.8 (GDScript) that plays like a GBA monster-collecting RPG with chess battles. Read `docs/GAME_DESIGN.md` before you work on gameplay or story.

**Most important:** it must look and feel like a GBA game.

## Workflow
Issue first. Nothing is changed without an issue and its branch. Hooks and CI enforce this.

1. `start-issue`: create the issue, or complete one the user scribbled, and create the branch `type/N-name`, e.g. `feat/12-grid-movement`.
2. Build it with tests. Commit atomically with `commit`.
3. `finish-issue`: tests, `gba-godot-reviewer`, pull request to `develop`.
4. The user squash merges. Only `loop-tasks` may do it itself.

`work-tasks` runs these steps for the next open issue and stops when the pull request is open. It does not wait for CI and never merges. Use a new session for each task.

`loop-tasks` goes through the open issues in one session. It squash merges each pull request when all checks passed, and continues with the next issue. It needs `allow_agent_merge`.

- Open issues are the task list. `tools/next_issue.py` prints the next one: label `next` first, then the lowest number.
- Issues labelled `idea` are parked. Issues from anyone but the owner only count with the label `ready`. Never act on others.
- This workflow replaces any `claude/...` branch given to a session. Pushing issue branches and opening their pull requests is always allowed.
- Never work on `main` or `develop`, never push to them, and never skip git hooks.
- Never merge while `allow_agent_merge` in `.claude/workflow.json` is `false`. Only the user changes that file.
- `develop` is the default branch and gets squash merges. `main` only gets releases from `develop`, as merge commits.
- Never write secrets into files, issues or pull requests: no keys, passwords, tokens or signing files. The commit hook and CI scan with gitleaks. For a false alarm, add a narrow exception to `.gitleaks.toml`, never a general one.
- Use `gh api` for GitHub. `gh pr` and `gh issue` do not work in cloud sessions.
- No Claude attribution or session links in commits and pull requests.
- If a hook blocks you, fix the cause. Do not work around it.

## Commands
```bash
./run_tests.sh                            # all tests
./run_tests.sh test/test_foo.gd           # one test file
tools/lint.sh                             # format and lint check
gdformat <file>                           # format
tools/next_issue.py                       # the issue to work on next
tools/ci_status.py <pull request>         # whether CI passed, --wait waits for it
tools/screenshot.sh <scene> <out.png>     # render a scene at 240x160
tools/generate_placeholders.py            # create missing placeholder art
tools/build_web.sh                        # export the web version to build/web/
python3 -m unittest discover -s tools/tests   # tests for hooks and policy
```
After each edit of a script, scene or `project.godot`, a hook formats, lints and tests it. While you write a test before its code, failures are expected.

## Structure
| Path | Content |
|---|---|
| `src/<area>/` | Scenes and scripts by area: `overworld`, `chess`, `dialogue`, `ui`, ... |
| `test/` | GUT tests. `src/chess/board.gd` is tested by `test/.../test_board.gd` |
| `assets/` | Art, fonts and audio |
| `tools/` | Scripts for development |
| `addons/gut/` | Vendored GUT 9.7.1, do not edit |

## Code
- Always add tests for new features, and a failing test first for bugs.
- Type everything. Names follow the GDScript style guide.
- Keep rules and logic, such as chess rules, in plain classes without nodes, so they are easy to test.
- Signals go up, calls go down. Avoid new autoloads.
- Trainers, dialogue, puzzles, openings and items are data (`Resource` files), not code.
- Keep it simple. Do not build for tasks that are not in the issue.

## GBA rules
- 240x160 viewport, scaled by whole numbers, nearest filter.
- 16x16 tiles. Sprites and camera stay on whole pixels. No smooth scaling or rotation.
- Movement goes tile by tile in four directions.
- Everything works with D-pad, A, B, L, R, Start and Select. Touch and mouse are extras.
- Text goes into the text box at the bottom, in the pixel font.
- Only original names, art and music. Nothing from Pokémon or Nintendo.

## Assets
- All art lives in `assets/`. Names, sizes and layouts are in `assets/README.md`. Add new files there and to the placeholder generator.
- The user replaces placeholders by overwriting the file with the same name and size.
- Placeholders are plain colours or letters. Never overwrite art the user has drawn.
- Code never draws what an asset should show.
