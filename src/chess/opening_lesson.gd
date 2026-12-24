class_name OpeningLesson
extends Resource
## What a teacher says about an opening. The files are in lessons/.

@export var opening: ChessOpening
## One text for every move of the opening.
@export_multiline var comments: Array[String] = []
## Said after the player repeated the opening.
@export_multiline var tip := ""
