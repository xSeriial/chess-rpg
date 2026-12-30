class_name BattleItem
extends Item
## An item that helps in a game of chess. Each use takes one from the bag.

enum Effect {
	## Takes back the last move of the player and the answer to it.
	TAKE_BACK,
	## Shows the best move.
	BEST_MOVE,
	## Shows the best move of the opponent if it were their turn.
	THREAT,
	## The next move of the opponent is a careless one.
	DISTRACTION,
	## A win gives twice the coins.
	DOUBLE_COINS,
	## Shows until the next move which side controls each square.
	XRAY,
}

@export var effect := Effect.TAKE_BACK
## Said when the item is used. Without it the effect starts at once.
@export var used: Dialogue
## Said when the item cannot help right now.
@export var useless: Dialogue
## Stands next to the board while a move is shown. At most 9 characters.
@export var status := ""
