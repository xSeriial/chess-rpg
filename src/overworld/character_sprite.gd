class_name CharacterSprite
extends Sprite2D
## Shows a sheet from assets/characters. Columns after the walk frames are idle frames, which play
## while the character stands still. A sheet without them just stands.

const WALK_COLUMNS := 3
## How long each frame is shown while standing, in GBA frames.
const IDLE_FRAME_TICKS := 16

var _idle_ticks := 0


func _ready() -> void:
	set_sheet(texture)


## Uses another sheet. Its width decides how many idle frames there are.
func set_sheet(sheet: Texture2D) -> void:
	# The old frame may not exist in the new sheet.
	frame_coords.x = 0
	texture = sheet
	hframes = sheet.get_width() / GridWalker.TILE_SIZE


## Turns the character. facing is one of the four Vector2i directions.
func face(facing: Vector2i) -> void:
	frame_coords.y = Player.SHEET_ROWS.find(facing)


## Shows a walk frame and starts the idle animation from the beginning.
func walk(stride: int) -> void:
	_idle_ticks = 0
	frame_coords.x = stride


## Call this once per tick while the character stands still.
func idle() -> void:
	frame_coords.x = idle_column(_idle_ticks, hframes)
	_idle_ticks += 1


## Shows the same frame as another sprite. This sheet may have fewer idle frames.
func copy_frame(other: CharacterSprite) -> void:
	var column := other.frame_coords.x
	frame_coords = Vector2i(column if column < hframes else 0, other.frame_coords.y)


## The column after some ticks: the standing frame, then every idle frame, then again.
static func idle_column(ticks: int, columns: int) -> int:
	var idle_columns := maxi(0, columns - WALK_COLUMNS)
	var step := ticks / IDLE_FRAME_TICKS % (idle_columns + 1)
	return 0 if step == 0 else WALK_COLUMNS + step - 1
