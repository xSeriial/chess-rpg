class_name ChessOpponent
extends Resource
## How well someone plays chess. The files in opponents/ go from beginner to master.

## The colour an opponent plays. RANDOM gives the player white in half of the games.
enum Colour { RANDOM, WHITE, BLACK }

## How much worse someone plays after an opening they are weak against.
const WEAK_MAX_DEPTH := 2
const WEAK_MISTAKE_CHANCE := 25
const WEAK_CARELESSNESS := 50

## Nobody gives up for this many hundredths of a pawn. Slightly less than a knight.
const ACCEPTED_LOSS := 300
## Behind by this much more, the chance to give up is 1 percent. Twice as much means 4 percent.
const RESIGN_SCALE := 200.0

@export var colour := Colour.RANDOM
## Moves of both sides to look ahead. Captures are always followed to their end.
@export_range(1, 6) var depth := 1
## Percent of the moves that are played without looking at the answer, on average. Quick
## moves are mistakes more often, up to twice as much, and slow ones less often.
@export_range(0, 100) var mistake_chance := 0
## The time for a move is random between these two.
@export_range(500, 5000) var min_thinking_msec := 1500
@export_range(500, 5000) var max_thinking_msec := 1500
## How much worse than the best move a move may look and still be played, in hundredths
## of a pawn. From about 900 on, nearly every move will do.
@export_range(0, 1000) var carelessness := 0
## The limit of resign_chance(). With 0 the opponent plays every game to its end.
@export_range(0, 100) var max_resign_chance := 30
## Played as long as the game follows them, each one only with its own side.
@export var openings: Array[ChessOpening] = []
## Walks into these openings when the player uses them, and plays worse for the rest of the game.
@export var weaknesses: Array[ChessOpening] = []
## Said once per game when the player completes such an opening. Nothing if it is empty.
@export_multiline var weakness_text := ""
## Said after pieces are lost or won.
@export var lines: BattleLines = preload("res://src/chess/lines.tres")
## How often, in percent. Queens always get a line, except with 0.
@export_range(0, 100) var line_chance := 50


## How likely the opponent gives up before this move, in percent. Almost never when only a bishop
## or knight is missing, and faster and faster with everything else.
func resign_chance(game: ChessGame, own_side: ChessPiece.Side) -> float:
	var behind := game.lead(ChessPiece.opponent(own_side)) - ACCEPTED_LOSS
	return minf(pow(maxi(behind, 0) / RESIGN_SCALE, 2), max_resign_chance)


func pick_side(random: RandomNumberGenerator) -> ChessPiece.Side:
	match colour:
		Colour.WHITE:
			return ChessPiece.Side.WHITE
		Colour.BLACK:
			return ChessPiece.Side.BLACK
	return ChessPiece.Side.WHITE if random.randi() % 2 == 0 else ChessPiece.Side.BLACK


func pick_thinking_msec(random: RandomNumberGenerator) -> int:
	return random.randi_range(min_thinking_msec, max_thinking_msec)


## The mistake chance for a move with this much time.
func mistake_chance_in(thinking_msec: int) -> int:
	if min_thinking_msec >= max_thinking_msec:
		return mistake_chance
	var haste := float(max_thinking_msec - thinking_msec) / (max_thinking_msec - min_thinking_msec)
	return mini(roundi(mistake_chance * 2 * haste), 100)


## The moves of the side to move that follow an opening. Weaknesses come first, so that the
## player can use them.
func opening_moves(board: ChessBoard) -> Array[ChessMove]:
	var moves := _next_moves(weaknesses, ChessPiece.opponent(board.turn), board)
	return moves if moves else _next_moves(openings, board.turn, board)


## True if the other side used an opening this opponent is weak against.
func is_weakened(game: ChessGame, own_side: ChessPiece.Side) -> bool:
	return weaknesses.any(
		func(opening: ChessOpening) -> bool:
			return opening.side != own_side and opening.was_played(game)
	)


## A comment on the last move, or nothing.
func comment(game: ChessGame, own_side: ChessPiece.Side, random: RandomNumberGenerator) -> String:
	var kind := game.last_win()
	var choices := lines.about(kind, game.board.turn == own_side)
	var chance := line_chance
	if kind == ChessPiece.Kind.QUEEN and line_chance > 0:
		chance = 100
	if choices.is_empty() or random.randi_range(1, 100) > chance:
		return ""
	return choices[random.randi() % choices.size()]


func weakened() -> ChessOpponent:
	var weak: ChessOpponent = duplicate()
	weak.depth = clampi(depth - 1, 1, WEAK_MAX_DEPTH)
	weak.mistake_chance = mini(mistake_chance + WEAK_MISTAKE_CHANCE, 100)
	weak.carelessness = carelessness + WEAK_CARELESSNESS
	return weak


## Plays without looking at the answer and forgets every opening.
func distracted() -> ChessOpponent:
	var careless: ChessOpponent = duplicate()
	careless.mistake_chance = 100
	careless.max_thinking_msec = min_thinking_msec
	careless.carelessness = maxi(carelessness, WEAK_CARELESSNESS)
	careless.openings = []
	careless.weaknesses = []
	return careless


static func _next_moves(
	from: Array[ChessOpening], side: ChessPiece.Side, board: ChessBoard
) -> Array[ChessMove]:
	var moves: Array[ChessMove] = []
	for opening in from:
		var move := opening.next_move(board) if opening.side == side else null
		if move:
			moves.append(move)
	return moves
