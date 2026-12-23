# Chess RPG

A story game in classic GBA style that teaches chess. Explore a pixel-art world, meet trainers and battle them on the chessboard.

Built with [Godot 4.8](https://godotengine.org). In early development.

## Run
Needs Godot 4.8. Import the project once after cloning:
```bash
godot --headless --import
```
Then start the game:
```bash
godot --path .
```

| Button | Keyboard | Gamepad |
|---|---|---|
| D-pad | Arrow keys | D-pad or left stick |
| A / B | X / Z | A / B |
| L / R | A / S | Shoulder buttons |
| Start / Select | Enter / Backspace | Start / Back |

## Test
```bash
./run_tests.sh
```

## Contribute
Every change starts with an issue. Set up once:
```bash
pip install gdtoolkit==4.8.0 pillow==13.0.0
git config core.hooksPath .githooks
```

- [Game design](docs/GAME_DESIGN.md)
- [Workflow and conventions](CLAUDE.md)
- [Open tasks](https://github.com/xSeriial/chess-rpg/issues)
