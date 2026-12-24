class_name DialogueChoice
extends Resource
## An answer the player can pick at the end of a dialogue.

## At most 27 characters.
@export var label := ""
## Follows when this choice is picked. Without it the dialogue ends.
@export var next: Dialogue
## A game of chess against this opponent starts when the dialogue is over. Without it there is
## no game.
@export var opponent: ChessOpponent
## Said back on the map when the player won the game.
@export var won: Dialogue
## Said back on the map after a loss, a draw or giving up.
@export var not_won: Dialogue
## The step of the story that a win or a complete lesson or puzzle completes. Without any of them,
## picking this choice completes it.
@export var win_step: StringName
## The step of the story that any end of the game completes.
@export var played_step: StringName
## The player gets this for a win or a complete lesson or puzzle.
@export var reward: Reward
## A teacher asks questions from one of these classes, picked at random.
@export var classes: Array[SchoolClass] = []
## This lesson or puzzle starts when the dialogue is over.
@export var lesson: LessonPlan
## This shop opens when the dialogue is over.
@export var shop: ShopStock
## The player sleeps until the next day.
@export var is_sleep := false
## The game is saved.
@export var is_save := false
