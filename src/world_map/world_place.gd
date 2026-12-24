class_name WorldPlace
extends Resource
## A city or a route on the world map.

## In the order of the columns of the sheet.
enum Look { CITY, ACROSS, DOWN }

## At most 20 characters.
@export var name := ""
@export var look := Look.CITY
## Where it is on the world map, in tiles of the screen.
@export var cells: Array[Vector2i] = []
## Everything that belongs to it, also buildings. Names of map files without their folder.
@export var maps: Array[String] = []
## Steps of the story that only happen there. They show that the player has been there, also in
## saved games from before the world map.
@export var steps: Array[StringName] = []


func is_visited(progress: StoryProgress) -> bool:
	return maps.any(progress.has_visited) or steps.any(progress.is_complete)
