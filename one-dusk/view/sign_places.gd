class_name SignPlaces
extends RefCounted

# Finds room on the screen for the signs over people and vehicles, and for words, so none of them cover each other.

const GAP := 3.0
const MARGIN := 4.0
# People this close to the edge still get their sign, pulled in so all of it shows.
const PAST_THE_EDGE := 60.0
# Beside its neighbor is better than above it, because the tail to its owner stays short.
const UP_COSTS := 1.5


# signs are [{head, size, urgent}], with head where the tail should point.
# Gives [{index, rect}] in the order to draw them. Urgent ones get the best places and are drawn last.
static func lay_out(signs: Array, screen: Vector2, taken: Array) -> Array[Dictionary]:
	var order := range(signs.size()).filter(func(i): return is_near(signs[i].head, screen))
	order = order.filter(func(i): return signs[i].urgent) + order.filter(func(i): return not signs[i].urgent)
	var used := taken.duplicate()
	var out: Array[Dictionary] = []
	for i in order:
		var size: Vector2 = signs[i].size
		var rect := nearest_free(Rect2(signs[i].head - Vector2(size.x / 2.0, size.y), size), used, screen)
		used.append(rect)
		out.append({"index": i, "rect": rect})
	out.reverse()
	return out


static func is_near(head: Vector2, screen: Vector2) -> bool:
	return Rect2(Vector2.ZERO, screen).grow(PAST_THE_EDGE).has_point(head)


# Names only move up or down, so they stay in line with whoever they belong to.
static func find_room(rect: Rect2, taken: Array, screen: Vector2) -> Rect2:
	var home := _pull_in(rect, screen)
	for step in [-1.0, 1.0]:
		var moved := home
		for other in taken.size():
			var hit := taken.find_custom(func(used): return used.intersects(moved))
			if hit < 0:
				break
			moved.position.y = taken[hit].position.y - moved.size.y - GAP if step < 0.0 else taken[hit].end.y + GAP
		if _pull_in(moved, screen) == moved:
			return moved
	return home


# Right where it was asked for, or the nearest spot touching whatever is in the way. Signs never go below something,
# because their tails point down. Words can.
static func nearest_free(rect: Rect2, taken: Array, screen: Vector2, can_go_below := false) -> Rect2:
	var home := _pull_in(rect, screen)
	var across := [home.position.x]
	var up := [home.position.y]
	for used: Rect2 in taken:
		across.append_array([used.position.x - home.size.x - GAP, used.end.x + GAP])
		up.append(used.position.y - home.size.y - GAP)
		if can_go_below:
			up.append(used.end.y + GAP)
	var best := home
	var best_cost := INF
	for x in across:
		for y in up:
			var cost: float = absf(x - home.position.x) + absf(y - home.position.y) * UP_COSTS
			var tried := Rect2(Vector2(x, y), home.size)
			if cost < best_cost and _pull_in(tried, screen) == tried and not taken.any(func(used): return used.intersects(tried)):
				best = tried
				best_cost = cost
	return best


static func _pull_in(rect: Rect2, screen: Vector2) -> Rect2:
	var least := Vector2.ONE * MARGIN
	return Rect2(rect.position.clamp(least, (screen - rect.size - least).max(least)), rect.size)
