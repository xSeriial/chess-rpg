class_name GridPath
extends RefCounted
## Finds ways over a map.


## The shortest way in four directions, without the first cell. Empty if there is none.
## is_blocked takes a cell and returns true if nobody can walk there.
static func find(from: Vector2i, to: Vector2i, is_blocked: Callable) -> Array[Vector2i]:
	var came_from: Dictionary[Vector2i, Vector2i] = {from: from}
	var open: Array[Vector2i] = [from]
	while open and to not in came_from:
		var cell: Vector2i = open.pop_front()
		for direction in Player.SHEET_ROWS:
			var next := cell + direction
			if next not in came_from and not is_blocked.call(next):
				came_from[next] = cell
				open.append(next)
	var way: Array[Vector2i] = []
	if to not in came_from:
		return way
	while to != from:
		way.push_front(to)
		to = came_from[to]
	return way
