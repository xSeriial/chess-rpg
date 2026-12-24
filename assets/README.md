# Assets

To replace a placeholder, overwrite its file. Keep the name, the size and the layout.
Use PNG with a transparent background, few colours and no smoothing.

| File | Size | Layout |
|---|---|---|
| `tiles/overworld.png` | 128x16 | 16x16 tiles: grass, path, water, tree, house wall, roof, door, floor |
| `tiles/indoor.png` | 128x16 | 16x16 tiles: floor, rug, wall, window, table, shelf, bed, plant |
| `tiles/water.png` | 256x80 | 4 frames side by side, each a block of 4x5 tiles. See [Water](#water) |
| `tiles/wind_grass.png` | 64x16 | 4 frames of one grass tile that sways in the wind |
| `characters/player.png` | 80x128 | 16x32 frames. Columns: stand, step left, step right, 2 idle frames. Rows: down, up, left, right |
| `characters/npc.png` | 80x128 | Same as the player |
| `objects/sign.png` | 16x16 | A sign the player can read |
| `pieces/classic.png` | 96x32 | 16x16 pieces: king, queen, rook, bishop, knight, pawn. Rows: white, black |
| `boards/classic.png` | 32x16 | 16x16 squares: light, dark |
| `ui/text_box.png` | 24x24 | Frame in 8x8 parts. Corners stay, edges and middle stretch |
| `ui/cursor.png` | 8x8 | Points right |
| `ui/advance_arrow.png` | 8x8 | Points down, shown when A continues the text |
| `ui/board_markers.png` | 64x16 | 16x16 markers: cursor, picked piece and last move, free target, capture |
| `ui/touch_pad.png` | 240x48 | 48x48 D-pads for touch screens: free, up, down, left, right pressed |
| `ui/touch_round_buttons.png` | 48x48 | 24x24 buttons. Columns: A, B. Rows: free, pressed |
| `ui/touch_flat_buttons.png` | 192x32 | 48x16 buttons. Columns: L, R, Start, Select. Rows: free, pressed |
| `ui/battle_background.png` | 240x160 | Full screen. The board covers 128x128 pixels from (8, 16) |
| `ui/title_background.png` | 240x160 | Full screen |
| `ui/title_logo.png` | 160x32 | Game name |

`tools/generate_placeholders.py` creates missing placeholders. It never changes existing files.

## Add a theme
Each theme has its own tile sheet in `tiles/`, and a map can use several of them.
1. Add `tiles/<theme>.png` with 16x16 tiles, a row in the table above and a placeholder in the generator.
2. Open `src/overworld/tiles.tres` in Godot, add the sheet as an atlas source and create its tiles.
3. Tick the custom data `solid` for tiles that block the player.
4. For animated tiles, put the frames side by side and set up the animation of the tile.

## Water
Every frame has the same 4x5 block of tiles. The shore is on these sides:

| | Column 1 | Column 2 | Column 3 | Column 4 |
|---|---|---|---|---|
| Row 1 | top, left | top | top, right | top, left, right |
| Row 2 | left | open water | right | left, right |
| Row 3 | bottom, left | bottom | bottom, right | bottom, left, right |
| Row 4 | top, bottom, left | top, bottom | top, bottom, right | all four |
| Row 5 | only the top left corner | only the top right corner | only the bottom left corner | only the bottom right corner |

Paint it in Godot with the terrain `water` in the tab "Terrains". The shores are placed automatically. Lakes and straight rivers work. Where a river bends or joins other water, or a lake has a bulge, make it at least 2 tiles wide, because there is no tile for narrower turns. Transparent shores show the layer below.

## Idle frames
All columns after the first 3 of a character sheet are idle frames. They play one after the other while the character stands still, and then it stands again. Any number works, also none: a sheet with 48 pixels in width has no idle animation.

## Add an NPC
1. Add `characters/<name>.png` in the layout of the player, a row in the table above and a placeholder in the generator.
2. Create an `NpcData` resource in `src/overworld/npcs/`. Set its image and dialogue.
3. Put `src/overworld/npc.tscn` directly under the map and set its data and the way it looks at the start.

## Add a door
1. Paint the door tile. Add a `Marker2D` with the script `src/overworld/door.gd` directly under the map, on the cell of the tile.
2. Do the same on the other map.
3. Set the target map and the name of the target door on both, and the direction the player comes out in.

## Font
The font is Press Start 2P, always used at 8 pixels or a multiple. Its licence is in `fonts/OFL.txt`.
