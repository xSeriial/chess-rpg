class_name ChessEngine
extends RefCounted
## Finds a move by looking ahead (alpha-beta search), at once or in a thread.

const MATE := 100000
const DRAW := 0
const NO_TASK := -1

## Set the seed for the same moves each time.
var random := RandomNumberGenerator.new()

var _end_msec := 0
## Written by the main thread, read by the search.
var _is_cancelled := false
var _task := NO_TASK
var _found: ChessMove


## Runs find_move() in a thread, so the screen does not freeze. Needs a call of finish().
## Returns the time the opponent takes, although the move can be found earlier.
func start(game: ChessGame, opponent: ChessOpponent) -> int:
	var thinking_msec := opponent.min_thinking_msec
	if game.legal_moves.size() > 1 and opponent.opening_moves(game.board).is_empty():
		thinking_msec = opponent.pick_thinking_msec(random)
	_task = WorkerThreadPool.add_task(
		func() -> void: _found = find_move(game, opponent, thinking_msec), false, "Chess engine"
	)
	return thinking_msec


func is_thinking() -> bool:
	return _task != NO_TASK and not WorkerThreadPool.is_task_completed(_task)


## Waits for the thread and returns its move, or null if nothing was started.
func finish() -> ChessMove:
	if _task != NO_TASK:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = NO_TASK
	return _found


## The game must have legal moves and must not change during the search. When the time is over
## the search stops, even if it did not look as far ahead as it should.
func find_move(game: ChessGame, opponent: ChessOpponent, thinking_msec: int) -> ChessMove:
	var opening_moves := opponent.opening_moves(game.board)
	if opening_moves:
		return opening_moves[random.randi() % opening_moves.size()]
	if opponent.is_weakened(game, game.board.turn):
		opponent = opponent.weakened()
	var moves: Array[ChessMove] = game.legal_moves.duplicate()
	_end_msec = Time.get_ticks_msec() + thinking_msec
	_shuffle(moves)
	if random.randi_range(1, 100) <= opponent.mistake_chance_in(thinking_msec):
		return _search_root(game, moves, 0, opponent.carelessness)
	_sort_captures_first(game.board, moves)
	var best := moves[0]
	for depth in range(1, opponent.depth + 1):
		var found := _search_root(game, moves, depth, opponent.carelessness)
		# An interrupted search did not see all moves.
		if _is_stopped():
			break
		best = found
		# The best move first makes the next, deeper search faster.
		moves.erase(best)
		moves.push_front(best)
	return best


## Makes the search return soon. The engine cannot be used again.
func cancel() -> void:
	_is_cancelled = true


func _is_stopped() -> bool:
	return _is_cancelled or Time.get_ticks_msec() >= _end_msec


## Picks one of the moves that are less than carelessness worse than the best one. Depth 0
## does not see the answer to the move.
func _search_root(
	game: ChessGame, moves: Array[ChessMove], depth: int, carelessness: int
) -> ChessMove:
	var best_score := -MATE * 2
	var scores: Array[int] = []
	for move in moves:
		var next := game.board.after(move)
		var score := DRAW
		if depth == 0:
			score = -ChessEvaluation.evaluate(next)
		elif not game.was_on_board(next):
			# Worse moves are never picked, so their exact scores do not matter.
			score = -_search(next, depth - 1, 1, -MATE * 2, carelessness - best_score)
		scores.append(score)
		best_score = maxi(best_score, score)
	# Nobody overlooks the fastest mate they found.
	if carelessness == 0 or best_score > MATE / 2:
		return moves[scores.find(best_score)]
	var good_moves: Array[ChessMove] = []
	for i in moves.size():
		if scores[i] > best_score - carelessness:
			good_moves.append(moves[i])
	return good_moves[random.randi() % good_moves.size()]


## The score for the side to move. Only exact between alpha and beta.
func _search(board: ChessBoard, depth: int, ply: int, alpha: int, beta: int) -> int:
	if _is_stopped() or board.is_insufficient_material():
		return DRAW
	var is_last := board.quiet_moves >= ChessGame.MAX_QUIET_MOVES
	if depth == 0 and not is_last:
		return _search_captures(board, alpha, beta)
	var has_legal_move := false
	var moves := board.possible_moves()
	_sort_captures_first(board, moves)
	for move in moves:
		var next := board.after(move)
		if next.can_take_king():
			continue
		if is_last:
			# Only a mate counts more than the fifty move rule.
			return DRAW
		has_legal_move = true
		alpha = maxi(alpha, -_search(next, depth - 1, ply + 1, -beta, -alpha))
		if alpha >= beta:
			return alpha
	if has_legal_move:
		return alpha
	# A mate in fewer moves is better.
	return ply - MATE if board.is_check() else DRAW


## Follows captures and promotions to their end, so that no exchange is judged halfway.
func _search_captures(board: ChessBoard, alpha: int, beta: int) -> int:
	alpha = maxi(alpha, ChessEvaluation.evaluate(board))
	if alpha >= beta or _is_stopped():
		return alpha
	var captures: Array[ChessMove] = board.possible_moves().filter(
		func(move: ChessMove) -> bool:
			return (
				board.piece_at(move.to) != ChessPiece.Kind.NONE
				or move.promotion != ChessPiece.Kind.NONE
			)
	)
	_sort_captures_first(board, captures)
	for move in captures:
		var next := board.after(move)
		if next.can_take_king():
			continue
		alpha = maxi(alpha, -_search_captures(next, -beta, -alpha))
		if alpha >= beta:
			break
	return alpha


## Good moves first let the search skip more of the others.
static func _sort_captures_first(board: ChessBoard, moves: Array[ChessMove]) -> void:
	var captures: Array[Array] = []
	var others: Array[ChessMove] = []
	for move in moves:
		var victim := board.kind_at(move.to)
		if victim == ChessPiece.Kind.NONE and move.promotion == ChessPiece.Kind.NONE:
			others.append(move)
		else:
			# The most valuable victim first, then the least valuable attacker.
			var gain := ChessEvaluation.VALUES[victim] + ChessEvaluation.VALUES[move.promotion]
			captures.append([gain * 16 - ChessEvaluation.VALUES[board.kind_at(move.from)], move])
	captures.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	moves.clear()
	for capture in captures:
		moves.append(capture[1])
	moves.append_array(others)


func _shuffle(moves: Array[ChessMove]) -> void:
	for i in range(moves.size() - 1, 0, -1):
		var other := random.randi_range(0, i)
		var move := moves[i]
		moves[i] = moves[other]
		moves[other] = move
