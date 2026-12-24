extends GutTest
## Talking to NPCs and reading signs, played with real button presses.

const TILES: TileSet = preload("res://src/overworld/tiles.tres")
const IMAGE: Texture2D = preload("res://assets/characters/player.png")
const START := Vector2i(2, 2)
const PADS: Dictionary[StringName, Vector2i] = Player.DIRECTIONS

var _map: OverworldMap
var _player: Player
var _box: DialogueBox
var _npc: Npc
var _sign: Sign


## The NPC stands below the player and the sign to the right.
func before_each() -> void:
	_map = OverworldMap.new()
	var ground := TileMapLayer.new()
	ground.tile_set = TILES
	for x in 5:
		for y in 5:
			ground.set_cell(Vector2i(x, y), 0, Vector2i.ZERO)
	_map.add_child(ground)
	_npc = _add("res://src/overworld/npc.tscn", "Npc", START + Vector2i.DOWN)
	_npc.data = NpcData.new()
	_npc.data.image = IMAGE
	_npc.data.dialogue = _dialogue("Hello")
	_npc.start_facing = 3
	_sign = _add("res://src/overworld/sign.tscn", "Sign", START + Vector2i.RIGHT)
	_sign.dialogue = _dialogue("Welcome")
	_player = _add("res://src/overworld/player.tscn", "Player", START)
	_box = load("res://src/dialogue/dialogue_box.tscn").instantiate()
	_box.name = "DialogueBox"
	_map.add_child(_box)
	add_child_autofree(_map)


func after_each() -> void:
	for action in PADS:
		Input.action_release(action)


func test_npc_looks_like_its_data_and_faces_the_start_direction() -> void:
	assert_eq(_npc_sprite().texture, IMAGE)
	assert_eq(_npc_sprite().frame_coords, Vector2i(0, 3))


func test_npc_plays_its_idle_frames() -> void:
	simulate(_npc, CharacterSprite.IDLE_FRAME_TICKS + 1, 0.0)
	assert_eq(_npc_sprite().frame_coords, Vector2i(3, 3))


func test_npcs_and_signs_block_the_way() -> void:
	assert_true(_map.is_blocked(_npc.cell()))
	assert_true(_map.is_blocked(_sign.cell()))
	assert_false(_map.is_blocked(START))


func test_a_talks_to_the_npc_in_front() -> void:
	_press_a()
	assert_true(_box.visible)
	assert_eq(_text(), "Hello")


func test_a_reads_the_sign_in_front() -> void:
	_tap(&"pad_right")
	_press_a()
	assert_true(_box.visible)
	assert_eq(_text(), "Welcome")


func test_a_does_nothing_in_front_of_an_empty_cell() -> void:
	_tap(&"pad_left")
	_press_a()
	assert_false(_box.visible)
	assert_false(_player.is_busy)


func test_a_does_nothing_during_a_step() -> void:
	_npc.position = Vector2((START + Vector2i.DOWN * 2) * 16)
	Input.action_press(&"pad_down")
	simulate(_player, 8, 0.0)
	_press_a()
	assert_false(_box.visible)
	simulate(_player, 8, 0.0)
	_press_a()
	assert_true(_box.visible)


func test_npc_turns_towards_the_player() -> void:
	for facing: Vector2i in Player.SHEET_ROWS:
		_npc.interact(facing, StoryProgress.new(), Inventory.new())
		assert_eq(Player.SHEET_ROWS[_npc_sprite().frame_coords.y], -facing)


func test_player_stands_still_until_the_dialogue_ends() -> void:
	_press_a()
	Input.action_press(&"pad_left")
	simulate(_player, 40, 0.0)
	assert_eq(_player.position, Vector2(START * 16))
	_press_a()
	assert_true(_box.visible, "completes the page")
	_press_a()
	assert_false(_box.visible, "the closing press does not open it again")
	simulate(_player, 40, 0.0)
	assert_lt(_player.position.x, START.x * 16.0)


func test_can_talk_again() -> void:
	for i in 3:
		_press_a()
	assert_false(_box.visible)
	_press_a()
	assert_true(_box.visible)


func test_whoever_stands_further_down_is_in_front() -> void:
	assert_true(_map.y_sort_enabled)


func _npc_sprite() -> Sprite2D:
	return _npc.get_node("Sprite")


func _text() -> String:
	return (_box.get_node("Frame/Text") as Label).text


func _add(scene: String, node_name: String, cell: Vector2i) -> Node2D:
	var node: Node2D = load(scene).instantiate()
	node.name = node_name
	node.position = Vector2(cell * GridWalker.TILE_SIZE)
	_map.add_child(node)
	return node


func _dialogue(page: String) -> Dialogue:
	var dialogue := Dialogue.new()
	dialogue.pages = [page]
	return dialogue


func _tap(action: StringName) -> void:
	Input.action_press(action)
	simulate(_player, 1, 0.0)
	Input.action_release(action)
	simulate(_player, GridWalker.TURN_TICKS, 0.0)


## Sends a real press and release through the engine.
func _press_a() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = &"button_a"
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
