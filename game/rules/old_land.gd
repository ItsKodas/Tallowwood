class_name OldLand
extends RefCounted

# Land saved when the plot was smaller grows to Plot.SIZE. New land goes on at both ends of the road and at the back, so what's
# there already stays in the middle: everything on it moves along the road by half the new width, and the new land gets fresh
# bush from the land's own number. state has plot_size once it's the size it should be.


# How far along the road an old save's things move.
static func moves_by(state: Dictionary) -> Vector2i:
	return Vector2i((Plot.SIZE.x - _size_of(state).x) / 2, 0)


static func is_old(state: Dictionary) -> bool:
	return _size_of(state) != Plot.SIZE


# Grows the land in state and moves everyone in places, {player: {position, ...}} as Session keeps them. Nothing happens to
# land that's grown already, so it's safe to call again.
static func grow(state: Dictionary, places := {}) -> void:
	if not is_old(state):
		return
	var old := _size_of(state)
	var by := moves_by(state)
	var by_half := by * 2
	for field in ["wild", "sprouted", "dents", "floors", "roofs", "soil"]:
		if state.get(field) is Dictionary:
			state[field] = _moved_keys(state[field], by)
	for field in ["walls", "plans"]:
		if state.get(field) is Dictionary:
			state[field] = _moved_keys(state[field], by_half)
	if state.get("no_parking") is Dictionary:
		state.no_parking = _moved_keys(state.no_parking, by.x)
	if state.get("stop_lines") is Dictionary:
		state.stop_lines = _moved_keys(state.stop_lines, by.x)
	# A string of lights on a wall hooks onto it by its half-tile edge. One on a post goes by the post's id.
	if state.get("strings") is Dictionary:
		for string in state.strings.values():
			for end in ["from", "to"]:
				if string is Dictionary and typeof(string.get(end)) == TYPE_VECTOR2I:
					string[end] += by_half
	for field in ["builds", "wanted"]:
		if state.get(field) is Dictionary:
			for build in state[field].values():
				if build is Dictionary:
					_move_build(build, by, by_half)
	# A planned move's pieces are named by where they are, and a build's ghost by where it's going. How far a group goes
	# stays the same.
	if state.get("moves") is Dictionary:
		for move in state.moves.values():
			if move is Dictionary and move.get("ats") is Array:
				move.ats = move.ats.map(func(at): return at + by_half if at is Vector2i else at)
			if move is Dictionary and move.get("to") is Dictionary:
				_move_build(move.to, by, by_half)
	if state.get("people") is Dictionary:
		for person in state.people.values():
			if person is Dictionary and person.get("out") is Dictionary and person.out.get("at") is Vector2:
				person.out.at += Vector2(by)
	for place in places.values():
		if place is Dictionary and place.get("position") is Vector2:
			place.position += Vector2(by)
	if state.get("wild") is Dictionary and state.get("number") is int:
		var was := Rect2i(by, old)
		var fresh := Plot.grow(state.number, by)
		for cell in fresh:
			if not was.has_point(cell):
				state.wild[cell] = fresh[cell]
	state.plot_size = Plot.SIZE


static func _size_of(state: Dictionary) -> Vector2i:
	var size: Variant = state.get("plot_size")
	return size if size is Vector2i else Plot.FIRST_SIZE


# The same dictionary with every key moved by: a cell or half tile, or a column number.
static func _moved_keys(was: Dictionary, by: Variant) -> Dictionary:
	var out := {}
	for key in was:
		out[key + by if typeof(key) == typeof(by) else key] = was[key]
	return out


static func _move_build(build: Dictionary, by: Vector2i, by_half: Vector2i) -> void:
	if build.get("cell") is Vector2i:
		build.cell += by
	if build.get("at") is Vector2:
		build.at += Vector2(by)
	if build.get("ledge") is Vector2i:
		build.ledge += by_half
