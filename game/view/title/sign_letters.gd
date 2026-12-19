class_name SignLetters
extends RefCounted

# Letters for road signs, worked out from simple shapes so the same ones come in any size. Only the ones our signs use.

const LETTERS := "ACDEGHIKLNOPRSTUWX1-"


# One letter in a box, with lines this thick. All in small pixels.
static func paint(image: Image, letter: String, box: Rect2i, thick: float, color: Color) -> void:
	for x in box.size.x:
		for y in box.size.y:
			if _has_ink(letter, Vector2(x, y) + Vector2.ONE * 0.5, Vector2(box.size), thick):
				image.set_pixelv(box.position + Vector2i(x, y), color)


# A row of letters, all the same size, this far apart.
static func write(image: Image, words: String, corner: Vector2i, size: Vector2i, gap: int, thick: float, color: Color) -> void:
	for i in words.length():
		paint(image, words[i], Rect2i(corner + Vector2i(i * (size.x + gap), 0), size), thick, color)


static func width(words: String, size: Vector2i, gap: int) -> int:
	return words.length() * (size.x + gap) - gap


static func _has_ink(letter: String, at: Vector2, size: Vector2, thick: float) -> bool:
	var is_left := at.x < thick
	var is_right := at.x > size.x - thick
	var is_top := at.y < thick
	var is_bottom := at.y > size.y - thick
	var is_middle := absf(at.y - size.y / 2.0) < thick / 2.0
	match letter:
		"L":
			return is_left or is_bottom
		"H":
			return is_left or is_right or is_middle
		"E":
			return is_left or is_top or is_bottom or is_middle and at.x < size.x * 0.85
		"N":
			var slant := (size.x - thick) * at.y / size.y
			return is_left or is_right or at.x > slant - thick * 0.1 and at.x < slant + thick * 1.1
		"A":
			var out := absf(at.x - size.x / 2.0)
			var edge := lerpf(thick * 0.7, size.x / 2.0, at.y / size.y)
			var is_bar := at.y > size.y * 0.6 and at.y < size.y * 0.6 + thick * 0.85
			return out < edge and (out > edge - thick * 1.1 or is_bar)
		"P":
			return is_left or _is_on_the_loop(at, Vector2(size.x, ceilf(size.y * 0.58)), thick, 0.0)
		"R":
			# Like P, with a leg that runs down and out from the bottom of the loop.
			var loop_foot := ceilf(size.y * 0.58)
			var leg_top := loop_foot - thick
			var leg := lerpf(size.x * 0.35, size.x - thick / 2.0, clampf((at.y - leg_top) / (size.y - leg_top), 0.0, 1.0))
			return is_left or _is_on_the_loop(at, Vector2(size.x, loop_foot), thick, 0.0) or at.y > leg_top and absf(at.x - leg) < thick * 0.6
		"D":
			return is_left or _is_on_the_loop(at, size, thick, 0.0)
		"O":
			return _is_on_the_loop(at, size, thick, 1.0)
		"C":
			return _is_on_the_loop(at, size, thick, 1.0) and not (at.x > size.x / 2.0 and absf(at.y - size.y / 2.0) < size.y * 0.16)
		"W":
			var is_centre := absf(at.x - size.x / 2.0) < thick / 2.0
			return is_left or is_right or is_centre and at.y > size.y * 0.4 or at.y > size.y - thick * 0.7
		"K":
			var arm := lerpf(thick * 0.8, size.x, absf(at.y - size.y / 2.0) / (size.y / 2.0))
			return is_left or at.x < arm and at.x > arm - thick * 1.5
		"G":
			var is_gap := at.x > size.x * 0.5 and at.y > size.y * 0.28 and at.y < size.y * 0.5
			var is_bar := at.x > size.x * 0.5 and at.y >= size.y * 0.5 and at.y < size.y * 0.5 + thick * 0.9
			return _is_on_the_loop(at, size, thick, 1.0) and not is_gap or is_bar
		"S":
			var is_side := is_left if at.y < size.y / 2.0 else is_right
			return (is_top or is_middle or is_bottom or is_side) and _is_in_round(at, Rect2(Vector2.ZERO, size), thick * 1.25, 1.0)
		"U":
			return is_left and at.y < size.y / 2.0 or is_right and at.y < size.y / 2.0 or at.y >= size.y / 2.0 and _is_on_the_loop(at, size, thick, 1.0)
		"T":
			return is_top or absf(at.x - size.x / 2.0) < thick / 2.0
		"I":
			return absf(at.x - size.x / 2.0) < thick / 2.0 or (is_top or is_bottom) and absf(at.x - size.x / 2.0) < thick * 1.2
		"X":
			var slope := (size.x - thick) * at.y / size.y + thick / 2.0
			return minf(absf(at.x - slope), absf(size.x - at.x - slope)) < thick * 0.6
		"1":
			return absf(at.x - size.x / 2.0) < thick / 2.0 or is_bottom or at.y < thick * 1.5 and at.x < size.x / 2.0 and at.x > size.x / 2.0 - thick * 1.5
		"-":
			return is_middle
	return false


# Between a rounded box and a smaller one inside it. round_left is 0 for square corners on the left.
static func _is_on_the_loop(at: Vector2, size: Vector2, thick: float, round_left: float) -> bool:
	var corner := thick * 1.25
	var hole := Rect2(Vector2.ZERO, size).grow(-thick)
	return _is_in_round(at, Rect2(Vector2.ZERO, size), corner, round_left) and not _is_in_round(at, hole, corner - thick * 0.75, round_left)


static func _is_in_round(at: Vector2, box: Rect2, corner: float, round_left: float) -> bool:
	if not box.has_point(at):
		return false
	var left := corner * round_left
	var nearest := Vector2(clampf(at.x, box.position.x + left, box.end.x - corner), clampf(at.y, box.position.y + corner, box.end.y - corner))
	if at.x < nearest.x and round_left == 0.0:
		return true
	return at.distance_to(nearest) <= corner or at.x == nearest.x or at.y == nearest.y
