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
