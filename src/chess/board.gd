class_name ChessBoard
extends RefCounted
## A chess position and its legal moves. A board never changes, every move makes a new one.
## Squares are numbered as seen by white: 0 is a8, 7 is h8 and 63 is h1.

const START_FEN := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const NO_SQUARE := -1

## A piece is its kind, plus this for black.
const BLACK_PIECE := 8
const LETTERS := " kqrbnp"
const CASTLING_LETTERS := "KQkq"
const PROMOTIONS: Array[ChessPiece.Kind] = [
	ChessPiece.Kind.QUEEN, ChessPiece.Kind.ROOK, ChessPiece.Kind.BISHOP, ChessPiece.Kind.KNIGHT
]

const STRAIGHT: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const DIAGONAL: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)
]
const ALL_DIRECTIONS: Array[Vector2i] = STRAIGHT + DIAGONAL
const KNIGHT_JUMPS: Array[Vector2i] = [
	Vector2i(-1, -2),
	Vector2i(1, -2),
	Vector2i(-2, -1),
	Vector2i(2, -1),
	Vector2i(-2, 1),
	Vector2i(2, 1),
	Vector2i(-1, 2),
	Vector2i(1, 2),
]

## Castling rights that are lost when a piece leaves or reaches the square. Bits as in
## CASTLING_LETTERS.
const LOST_CASTLING := {63: 1, 56: 2, 60: 3, 7: 4, 0: 8, 4: 12}

## The side to move.
var turn := ChessPiece.Side.WHITE
## Moves of both sides since the last capture or pawn move.
var quiet_moves := 0

var _cells := PackedByteArray()
var _castling := 0
## The square a pawn just skipped, or NO_SQUARE.
var _en_passant := NO_SQUARE


## Reads a position in FEN, which must be valid. The full move number is not used.
static func from_fen(fen: String = START_FEN) -> ChessBoard:
	var board := ChessBoard.new()
	var fields := fen.split(" ")
	for letter in fields[0].replace("/", ""):
		if letter.is_valid_int():
			for i in letter.to_int():
				board._cells.append(ChessPiece.Kind.NONE)
		else:
			var kind := LETTERS.find(letter.to_lower())
			board._cells.append(kind if letter == letter.to_upper() else kind + BLACK_PIECE)
	board.turn = ChessPiece.Side.WHITE if fields[1] == "w" else ChessPiece.Side.BLACK
	for i in CASTLING_LETTERS.length():
		if CASTLING_LETTERS[i] in fields[2]:
			board._castling |= 1 << i
	if fields[3] != "-":
		board._en_passant = ChessMove.square(fields[3])
	if fields.size() > 4:
		board.quiet_moves = fields[4].to_int()
	return board


## The piece on a square as its kind, plus BLACK_PIECE for black. 0 if it is empty.
func piece_at(square: int) -> int:
	return _cells[square]


## All 64 squares as in piece_at().
func pieces() -> PackedByteArray:
	return _cells


func kind_at(square: int) -> ChessPiece.Kind:
	return (_cells[square] % BLACK_PIECE) as ChessPiece.Kind


## Only useful if there is a piece on the square.
func side_at(square: int) -> ChessPiece.Side:
	return ChessPiece.Side.BLACK if _cells[square] > BLACK_PIECE else ChessPiece.Side.WHITE


## How many pieces of a side could take on a square. Pieces lined up behind each other all count,
## such as two rooks on a file, but pins do not matter.
func count_attackers(square: int, by: ChessPiece.Side) -> int:
	var offset := BLACK_PIECE if by == ChessPiece.Side.BLACK else 0
	var count := 0
	for jump in KNIGHT_JUMPS:
		var from := _step(square, jump)
		if from != NO_SQUARE and _cells[from] == ChessPiece.Kind.KNIGHT + offset:
			count += 1
	for direction in ALL_DIRECTIONS:
		count += _count_line(square, direction, by)
	return count


## Moves that do not leave the own king in check.
func legal_moves() -> Array[ChessMove]:
	var moves: Array[ChessMove] = []
	for move in possible_moves():
		if not after(move).can_take_king():
			moves.append(move)
	return moves


## All moves of the side to move, also those that leave its king in check.
func possible_moves() -> Array[ChessMove]:
	var moves: Array[ChessMove] = []
	for square in 64:
		if _cells[square] == ChessPiece.Kind.NONE or side_at(square) != turn:
			continue
		match kind_at(square):
			ChessPiece.Kind.KING:
				_add_steps(moves, square, ALL_DIRECTIONS, false)
				_add_castling(moves, square)
			ChessPiece.Kind.QUEEN:
				_add_steps(moves, square, ALL_DIRECTIONS, true)
			ChessPiece.Kind.ROOK:
				_add_steps(moves, square, STRAIGHT, true)
			ChessPiece.Kind.BISHOP:
				_add_steps(moves, square, DIAGONAL, true)
			ChessPiece.Kind.KNIGHT:
				_add_steps(moves, square, KNIGHT_JUMPS, false)
			ChessPiece.Kind.PAWN:
				_add_pawn_moves(moves, square)
	return moves


## The position if the side to move did nothing. It must not be in check.
func after_passing() -> ChessBoard:
	var next := ChessBoard.new()
	next._cells = _cells
	next._castling = _castling
	next.turn = ChessPiece.opponent(turn)
	next.quiet_moves = quiet_moves + 1
	return next


## The position after a possible move.
func after(move: ChessMove) -> ChessBoard:
	var next := ChessBoard.new()
	next._cells = _cells.duplicate()
	next.turn = ChessPiece.opponent(turn)
	next._castling = (
		_castling & ~(LOST_CASTLING.get(move.from, 0) | LOST_CASTLING.get(move.to, 0))
	)
	var kind := kind_at(move.from)
	var is_quiet := kind != ChessPiece.Kind.PAWN and _cells[move.to] == ChessPiece.Kind.NONE
	next.quiet_moves = quiet_moves + 1 if is_quiet else 0

	next._move_piece(move.from, move.to)
	if move.promotion != ChessPiece.Kind.NONE:
		next._cells[move.to] += move.promotion - ChessPiece.Kind.PAWN
	if kind == ChessPiece.Kind.PAWN:
		if move.to == _en_passant:
			next._cells[move.to - _forward(turn) * 8] = ChessPiece.Kind.NONE
		elif absi(move.to - move.from) == 16:
			next._en_passant = (move.from + move.to) / 2
	elif kind == ChessPiece.Kind.KING and move.to - move.from == 2:
		next._move_piece(move.to + 1, move.to - 1)
	elif kind == ChessPiece.Kind.KING and move.from - move.to == 2:
		next._move_piece(move.to - 2, move.to + 1)
	return next


## True if the side to move is in check.
func is_check() -> bool:
	return _is_king_attacked(turn)


## True if the last move was illegal because it left its own king in check.
func can_take_king() -> bool:
	return _is_king_attacked(ChessPiece.opponent(turn))


## True if neither side can ever give mate.
func is_insufficient_material() -> bool:
	var knights := 0
	var bishops_on := [0, 0]
	for square in 64:
		match kind_at(square):
			ChessPiece.Kind.QUEEN, ChessPiece.Kind.ROOK, ChessPiece.Kind.PAWN:
				return false
			ChessPiece.Kind.KNIGHT:
				knights += 1
			ChessPiece.Kind.BISHOP:
				bishops_on[(square / 8 + square) % 2] += 1
	if knights > 0:
		return knights + bishops_on[0] + bishops_on[1] == 1
	return bishops_on.min() == 0


## True if both positions count as the same for the repetition rule: same pieces, same
## side to move and same possible moves.
func is_same_position(other: ChessBoard) -> bool:
	return (
		turn == other.turn
		and _castling == other._castling
		and _cells == other._cells
		and _en_passant_target() == other._en_passant_target()
	)


## The skipped square only matters if a pawn can really capture there.
func _en_passant_target() -> int:
	if _en_passant != NO_SQUARE:
		for move in legal_moves():
			if move.to == _en_passant and kind_at(move.from) == ChessPiece.Kind.PAWN:
				return _en_passant
	return NO_SQUARE


func _move_piece(from: int, to: int) -> void:
	_cells[to] = _cells[from]
	_cells[from] = ChessPiece.Kind.NONE


## The row direction of pawns.
static func _forward(side: ChessPiece.Side) -> int:
	return -1 if side == ChessPiece.Side.WHITE else 1


## The square one step further, or NO_SQUARE beyond the edge.
static func _step(square: int, step: Vector2i) -> int:
	var file := square % 8 + step.x
	var row := square / 8 + step.y
	if file < 0 or file > 7 or row < 0 or row > 7:
		return NO_SQUARE
	return row * 8 + file


func _is_king_attacked(side: ChessPiece.Side) -> bool:
	var king := _cells.find(
		ChessPiece.Kind.KING + (BLACK_PIECE if side == ChessPiece.Side.BLACK else 0)
	)
	return _is_attacked(king, ChessPiece.opponent(side))


func _count_line(square: int, direction: Vector2i, by: ChessPiece.Side) -> int:
	var is_straight := direction.x == 0 or direction.y == 0
	var sliders: Array[ChessPiece.Kind] = [
		ChessPiece.Kind.QUEEN, ChessPiece.Kind.ROOK if is_straight else ChessPiece.Kind.BISHOP
	]
	var is_pawn_line := not is_straight and direction.y == -_forward(by)
	var count := 0
	var from := _step(square, direction)
	var is_next := true
	while from != NO_SQUARE:
		var kind := kind_at(from)
		if kind != ChessPiece.Kind.NONE:
			if side_at(from) != by:
				break
			if kind == ChessPiece.Kind.KING:
				return count + (1 if is_next else 0)
			if not (kind in sliders or (kind == ChessPiece.Kind.PAWN and is_next and is_pawn_line)):
				break
			count += 1
		from = _step(from, direction)
		is_next = false
	return count


func _is_attacked(square: int, by: ChessPiece.Side) -> bool:
	var offset := BLACK_PIECE if by == ChessPiece.Side.BLACK else 0
	for jump in KNIGHT_JUMPS:
		var from := _step(square, jump)
		if from != NO_SQUARE and _cells[from] == ChessPiece.Kind.KNIGHT + offset:
			return true
	for direction in ALL_DIRECTIONS:
		var is_straight := direction.x == 0 or direction.y == 0
		var from := _step(square, direction)
		if from == NO_SQUARE:
			continue
		var neighbour := _cells[from] - offset
		if neighbour == ChessPiece.Kind.KING:
			return true
		if neighbour == ChessPiece.Kind.PAWN and not is_straight and direction.y == -_forward(by):
			return true
		while from != NO_SQUARE and _cells[from] == ChessPiece.Kind.NONE:
			from = _step(from, direction)
		if from == NO_SQUARE:
			continue
		var slider := _cells[from] - offset
		if (
			slider == ChessPiece.Kind.QUEEN
			or slider == (ChessPiece.Kind.ROOK if is_straight else ChessPiece.Kind.BISHOP)
		):
			return true
	return false


func _add_steps(moves: Array[ChessMove], from: int, steps: Array[Vector2i], slides: bool) -> void:
	for step in steps:
		var to := _step(from, step)
		while to != NO_SQUARE:
			var is_empty := _cells[to] == ChessPiece.Kind.NONE
			if is_empty or side_at(to) != turn:
				moves.append(ChessMove.new(from, to))
			if not slides or not is_empty:
				break
			to = _step(to, step)


func _add_castling(moves: Array[ChessMove], king: int) -> void:
	var rights := _castling >> (2 if turn == ChessPiece.Side.BLACK else 0)
	if rights & 3 == 0 or _is_attacked(king, ChessPiece.opponent(turn)):
		return
	if rights & 1 and _are_empty([king + 1, king + 2]):
		if not _is_attacked(king + 1, ChessPiece.opponent(turn)):
			moves.append(ChessMove.new(king, king + 2))
	if rights & 2 and _are_empty([king - 1, king - 2, king - 3]):
		if not _is_attacked(king - 1, ChessPiece.opponent(turn)):
			moves.append(ChessMove.new(king, king - 2))


func _are_empty(squares: Array[int]) -> bool:
	return squares.all(func(square: int) -> bool: return _cells[square] == ChessPiece.Kind.NONE)


func _add_pawn_moves(moves: Array[ChessMove], from: int) -> void:
	var forward := _forward(turn)
	var home_row := 6 if turn == ChessPiece.Side.WHITE else 1
	var ahead := from + forward * 8
	if _cells[ahead] == ChessPiece.Kind.NONE:
		_add_pawn_move(moves, from, ahead)
		var two_ahead := ahead + forward * 8
		if from / 8 == home_row and _cells[two_ahead] == ChessPiece.Kind.NONE:
			moves.append(ChessMove.new(from, two_ahead))
	for side_step: int in [-1, 1]:
		var to := _step(from, Vector2i(side_step, forward))
		if to == NO_SQUARE:
			continue
		if to == _en_passant or (_cells[to] != ChessPiece.Kind.NONE and side_at(to) != turn):
			_add_pawn_move(moves, from, to)


func _add_pawn_move(moves: Array[ChessMove], from: int, to: int) -> void:
	if to / 8 != 0 and to / 8 != 7:
		moves.append(ChessMove.new(from, to))
		return
	for kind in PROMOTIONS:
		moves.append(ChessMove.new(from, to, kind))
