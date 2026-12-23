class_name ChessOpponent
extends Resource
## How well someone plays chess. The files in opponents/ go from beginner to master.

## Moves of both sides to look ahead. Captures are always followed to their end.
@export_range(1, 6) var depth := 1
## Percent of the moves that are played without looking at the answer, on average. Quick
## moves are mistakes more often, up to twice as much, and slow ones less often.
@export_range(0, 100) var mistake_chance := 0
## The time for a move is random between these two.
@export_range(500, 5000) var min_thinking_msec := 1500
@export_range(500, 5000) var max_thinking_msec := 1500
## How much worse than the best move a move may look and still be played, in hundredths
## of a pawn.
@export_range(0, 300) var carelessness := 0


func pick_thinking_msec(random: RandomNumberGenerator) -> int:
	return random.randi_range(min_thinking_msec, max_thinking_msec)


## The mistake chance for a move with this much time.
func mistake_chance_in(thinking_msec: int) -> int:
	if min_thinking_msec >= max_thinking_msec:
		return mistake_chance
	var haste := float(max_thinking_msec - thinking_msec) / (max_thinking_msec - min_thinking_msec)
	return mini(roundi(mistake_chance * 2 * haste), 100)
