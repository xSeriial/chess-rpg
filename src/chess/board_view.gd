class_name BoardView
extends Node2D
## Draws a chess board with its pieces and markers.

## The piece has arrived. The board is still the one from before the move.
signal slid

## In the order of the marker sheet.
enum Marker { CURSOR, HIGHLIGHT, TARGET, CAPTURE }

const SQUARE := 16
const SLIDE_TICKS := 12

@export var squares: Texture2D
@export var pieces: Texture2D
@export var markers: Texture2D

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
	for square in 64:
		if _sliding == null or square != _sliding.from:
			_draw_piece(square)
	if _sliding:
		_draw_piece(_sliding.from)
	for square in targets:
		var is_free := board.kind_at(square) == ChessPiece.Kind.NONE
		_draw_marker(Marker.TARGET if is_free else Marker.CAPTURE, square)
	_draw_marker(Marker.CURSOR, cursor)


func _draw_piece(square: int) -> void:
	var kind := board.kind_at(square)
	if kind != ChessPiece.Kind.NONE:
		_draw_tile(pieces, Vector2i(kind - 1, board.side_at(square)), piece_position(square))


func _draw_marker(marker: Marker, square: int) -> void:
	_draw_tile(markers, Vector2i(marker, 0), _corner(square))


func _draw_tile(sheet: Texture2D, tile: Vector2i, at: Vector2i) -> void:
	var size := Vector2i(SQUARE, SQUARE)
	draw_texture_rect_region(sheet, Rect2(at, size), Rect2(tile * SQUARE, size))


func _corner(square: int) -> Vector2i:
	return cell_of(square) * SQUARE
