class_name OverworldMap
extends Node2D
## A map made of tile layers with a player, a dialogue box, NPCs and signs.
## Everyone starts where the scene puts them.

const SOLID := "solid"

@onready var _player: Player = $Player
@onready var _dialogue_box: DialogueBox = $DialogueBox


func _ready() -> void:
	# Whoever stands further down is drawn in front.
	y_sort_enabled = true
	_player.interacted.connect(_on_player_interacted)
	_dialogue_box.finished.connect(_on_dialogue_finished)
	_player.enter(Vector2i(_player.position) / GridWalker.TILE_SIZE, is_blocked)


## Blocked are cells without any tile, with a solid tile on any layer, or with an NPC or sign.
func is_blocked(cell: Vector2i) -> bool:
	if _find_interactable(cell):
		return true
	var has_tile := false
	for child in get_children():
		var layer := child as TileMapLayer
		var tile := layer.get_cell_tile_data(cell) if layer else null
		if tile == null:
			continue
		if tile.get_custom_data(SOLID):
			return true
		has_tile = true
	return not has_tile


func _find_interactable(cell: Vector2i) -> Interactable:
	for child in get_children():
		var interactable := child as Interactable
		if interactable and interactable.cell() == cell:
			return interactable
	return null


func _on_player_interacted(cell: Vector2i, facing: Vector2i) -> void:
	var interactable := _find_interactable(cell)
	if interactable == null:
		return
	_player.is_busy = true
	_dialogue_box.open(interactable.interact(facing))


func _on_dialogue_finished() -> void:
	_player.is_busy = false
