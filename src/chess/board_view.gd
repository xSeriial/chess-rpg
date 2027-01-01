class_name BoardView
extends Node2D
## Draws a chess board with its pieces and markers.

## The piece has arrived. The board is still the one from before the move.
signal slid

## In the order of the marker sheet.
enum Marker { CURSOR, HIGHLIGHT, TARGET, CAPTURE }
## In the order of the control sheet, and of the rows of the number sheet.
enum Holder { OWN, OPPONENT }

const SQUARE := 16
const SLIDE_TICKS := 12
const NUMBER := Vector2i(8, 8)
const MAX_NUMBER := 9

@export var squares: Texture2D
@export var pieces: Texture2D
@export var markers: Texture2D
## Squares that one side controls, and the numbers on them.
@export var controls: Texture2D
@export var numbers: Texture2D

var board: ChessBoard:
	set(value):
		board = value
		queue_redraw()
## The side the board is seen from.
var bottom_side := ChessPiece.Side.WHITE:
	set(value):
		bottom_side = value
		queue_redraw()
var cursor := 0:
	set(value):
		cursor = value
		queue_redraw()
## The picked piece or the last move.
var highlights: Array[int] = []:
	set(value):
		highlights = value
		queue_redraw()
## Where the picked piece can go.
var targets: Array[int] = []:
	set(value):
		targets = value
		queue_redraw()

## Shows which side controls each square, and with how many pieces.
var has_xray := false:
	set(value):
		has_xray = value
		queue_redraw()

var _sliding: ChessMove
var _ticks := 0


func _ready() -> void:
	set_physics_process(false)


## Shows the board and pieces that the player uses.
func dress(inventory: Inventory) -> void:
	var board_look := inventory.used(Cosmetic.Kind.BOARD)
	if board_look:
		squares = board_look.picture
	var pieces_look := inventory.used(Cosmetic.Kind.PIECES)
	if pieces_look:
		pieces = pieces_look.picture
	queue_redraw()


func slide(move: ChessMove) -> void:
	_sliding = move
	_ticks = 0
	set_physics_process(true)


## The column and row of a square on the screen.
func cell_of(square: int) -> Vector2i:
	var place := square if bottom_side == ChessPiece.Side.WHITE else 63 - square
	return Vector2i(place % 8, place / 8)


## The square in a column and row on the screen.
func square_at(cell: Vector2i) -> int:
	var place := cell.y * 8 + cell.x
	return place if bottom_side == ChessPiece.Side.WHITE else 63 - place


## How many pieces of the bottom side and of the other side reach a square.
func reach_of(square: int) -> Vector2i:
	return Vector2i(
		board.count_attackers(square, bottom_side),
		board.count_attackers(square, ChessPiece.opponent(bottom_side))
	)


## True if one side holds the square with the X-ray. Highlighted squares keep their marker, so
## that a hint and the last move stay visible.
func is_coloured(square: int) -> bool:
	var reach := reach_of(square)
	return has_xray and reach.x != reach.y and square not in highlights


## Where the piece of a square is drawn, in whole pixels.
func piece_position(square: int) -> Vector2i:
	var start := _corner(square)
	if _sliding == null or square != _sliding.from:
		return start
	return start + (_corner(_sliding.to) - start) * _ticks / SLIDE_TICKS


func _physics_process(_delta: float) -> void:
	_ticks += 1
	queue_redraw()
	if _ticks == SLIDE_TICKS:
		set_physics_process(false)
		_sliding = null
		slid.emit()


func _draw() -> void:
	for square in 64:
		_draw_tile(squares, Vector2i((square / 8 + square) % 2, 0), _corner(square))
	for square in highlights:
		_draw_marker(Marker.HIGHLIGHT, square)
	if board == null:
		return
	var reaches: Array[Vector2i] = []
	if has_xray:
		for square in 64:
			reaches.append(reach_of(square))
			if is_coloured(square):
				var is_own := reaches[square].x > reaches[square].y
				var holder := Holder.OWN if is_own else Holder.OPPONENT
				_draw_tile(controls, Vector2i(holder, 0), _corner(square))
	for square in 64:
		if _sliding == null or square != _sliding.from:
			_draw_piece(square)
	if _sliding:
		_draw_piece(_sliding.from)
	for square in reaches.size():
		_draw_reach(square, reaches[square])
	for square in targets:
		var is_free := board.kind_at(square) == ChessPiece.Kind.NONE
		_draw_marker(Marker.TARGET if is_free else Marker.CAPTURE, square)
	_draw_marker(Marker.CURSOR, cursor)


func _draw_piece(square: int) -> void:
	var kind := board.kind_at(square)
	if kind != ChessPiece.Kind.NONE:
		_draw_tile(pieces, Vector2i(kind - 1, board.side_at(square)), piece_position(square))


## The number of the bottom side is in the upper left corner, and the other one across. There is
## none for a side that does not reach the square.
func _draw_reach(square: int, reach: Vector2i) -> void:
	if reach.x == reach.y:
		return
	for holder: Holder in Holder.values():
		if reach[holder] == 0:
			continue
		var frame := Vector2i(mini(reach[holder], MAX_NUMBER) - 1, holder)
		var at := _corner(square) + NUMBER * holder
		draw_texture_rect_region(numbers, Rect2(at, NUMBER), Rect2(frame * NUMBER, NUMBER))


func _draw_marker(marker: Marker, square: int) -> void:
	_draw_tile(markers, Vector2i(marker, 0), _corner(square))


func _draw_tile(sheet: Texture2D, tile: Vector2i, at: Vector2i) -> void:
	var size := Vector2i(SQUARE, SQUARE)
	draw_texture_rect_region(sheet, Rect2(at, size), Rect2(tile * SQUARE, size))


func _corner(square: int) -> Vector2i:
	return cell_of(square) * SQUARE
