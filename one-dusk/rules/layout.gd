class_name Layout
extends RefCounted

# The map, 24 by 16 cells, x across and y down. Road along the bottom edge.
#
#   y 0   . . . . . . . . . . . . . . . . . . . . . . . .
#   y 1   H H . . . . . R R R . . . . S S S S . . . . A .      H hill, R rack, S shelves, A radio
#   y 2   H H . . . . . . . . . . . . . . . . . . . . . .
#   y 3   . . . . . K K . . . . . . . . . . . . . . . . .      K chopping board
#   y 4   . . . . . . . F F P P . . . . Q Q Q Q . . . . .      F P the sauce fire and pot, Q pass
#   y 5   C C C C . . . F F P P . . . . . . . . . . . . .      C creek
#   y 6   C C C C . . . . . . . . . . . . . . . . . . . .      the Cook and the fire person stand here, between the pots
#   y 7   . . . . . . . f f p p . . . . . . . . . . . . .      f p the meat fire and pot
#   y 8   . . . . . . . f f p p . . . . . . . . . . . . .
#   y 9   W W . . . . . . b b b b b b b b b b b b . . . .      W wood pile, b bench area
#   y 11  D D . . . . . . b b b b b b b b b b b b . . . .      D roadside drop
#   y 12  D D . . . . . . . . . . . . . . . . . . . . . .
#   y 13  . . . . . . . . . . . . . . . . . . . . . . G G      G the Sign
#   y 14  . . 1 2 3 4 5 6 7 8 9 ... the yard row, 20 squares ... G G
#   y 15  = = = = = = = = = = = = = = = = = = = = = = = =      road
const ROAD := Rect2i(0, 15, 24, 1)
const YARD_ROW_START := Vector2i(2, 14)
const BENCH_AREA := Rect2i(8, 9, 12, 3)
const STATIONS := {
	"hill": Rect2i(1, 1, 2, 2),
	"creek": Rect2i(1, 5, 4, 2),
	"chopping_board": Rect2i(5, 3, 2, 1),
	"sauce_pot": Rect2i(9, 4, 2, 2),
	"sauce_fire": Rect2i(7, 4, 2, 2),
	"meat_pot": Rect2i(9, 7, 2, 2),
	"meat_fire": Rect2i(7, 7, 2, 2),
	"rack": Rect2i(7, 1, 3, 1),
	"shelves": Rect2i(14, 1, 4, 1),
	"pass": Rect2i(14, 4, 4, 1),
	"wood": Rect2i(1, 9, 2, 2),
	"radio": Rect2i(21, 1, 1, 1),
	"sign": Rect2i(22, 13, 2, 2),
	"drop": Rect2i(0, 11, 2, 2),
}


static func max_squares() -> int:
	return Tuning.YARD_SQUARES + Tuning.PARKING_SQUARES * Tuning.PARKING_DAYS


# Squares are numbered from 1 (R23).
static func yard_cell(square: int) -> Vector2i:
	return YARD_ROW_START + Vector2i(square - 1, 0)


static func what_is_at(cell: Vector2i) -> String:
	if not Rect2i(0, 0, Tuning.GRID_WIDTH, Tuning.GRID_HEIGHT).has_point(cell):
		return "outside"
	if ROAD.has_point(cell):
		return "road"
	if cell.y == YARD_ROW_START.y and cell.x >= YARD_ROW_START.x and cell.x < YARD_ROW_START.x + max_squares():
		return "yard"
	for name in STATIONS:
		if STATIONS[name].has_point(cell):
			return name
	return ""
