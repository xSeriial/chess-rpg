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
