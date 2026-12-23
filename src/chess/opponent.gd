class_name ChessOpponent
extends Resource
## How well someone plays chess. The files in opponents/ go from beginner to master.

## Moves of both sides to look ahead. Captures are always followed to their end.
@export_range(1, 6) var depth := 1
## Percent of the moves that are played without looking at the answer.
@export_range(0, 100) var mistake_chance := 0
## How much worse than the best move a move may look and still be played, in hundredths
## of a pawn.
@export_range(0, 300) var carelessness := 0
