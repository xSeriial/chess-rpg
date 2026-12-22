class_name OverworldMap
extends Node2D
## A map made of tile layers with a player. The player starts where the scene puts them.

const SOLID := "solid"

@onready var _player: Player = $Player


func _ready() -> void:
	_player.enter(Vector2i(_player.position) / GridWalker.TILE_SIZE, is_blocked)


## Blocked are cells without any tile, and cells with a solid tile on any layer.
func is_blocked(cell: Vector2i) -> bool:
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
