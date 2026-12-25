extends "res://tools/trailer/scene.gd"

# A building goes up a piece at a time, over one day: the floor, the walls, what's inside, then the roof. The pieces go in on the
# song's beats.

const Place := preload("res://tools/trailer/place.gd")
const Cut := preload("res://tools/trailer/cut.gd")
const BEAT := Cut.BAR / 4.0
# In beats: when each part starts and how long each goes for. The last beats are for looking at it.
const FLOOR := Vector2(0.0, 2.0)
const WALLS := Vector2(2.0, 6.0)
const INSIDE := 8.0
const ROOF := 9.0
const LAMPS := 10.0
# The day goes by as they build.
const HOURS := Vector2(8.0, 16.8)
const AT := {"Jo": [Vector2(51.8, 1.9), PI / 2.0, "hammer", "hammer"], "Sam": [Vector2(54.0, 5.2), PI, "hammer", "hammer"],
	"Bec": [Vector2(49.4, 1.9), PI / 2.0, "hammer", "hammer"], "Tom": [Vector2(43.4, 2.0), 0.5, "planks", ""]}

var _todo := []


func setup(stage) -> void:
	stage.weather("clear")
	Place.clear(Place.YARD, true)
	Place.light(stage, HOURS.x)
	Place.store(stage, "planks_stockpile", Vector2i(41, 5), {"planks": 200})
	stage.put("workbench", Vector2i(42, 8))
	var floors := Place.shop_floor()
	for i in floors.size():
		_todo.append([FLOOR.x + FLOOR.y * i / floors.size(), func(): stage.piece("timber_floor", floors[i])])
	var walls := Place.shop_walls()
	for i in walls.size():
		_todo.append([WALLS.x + WALLS.y * i / walls.size(), func(): stage.piece(walls[i][1], walls[i][0])])
	_todo.append([INSIDE, func(): Place.fit_out(stage)])
	_todo.append([ROOF, func(): Place.roof_shop()])
	_todo.append([LAMPS, func():
		stage.put("lantern", Vector2i(45, 1))
		stage.put("lantern", Vector2i(53, 1))
		stage.put("menu_board", Vector2i(51, 1))
		stage.put("planter", Vector2i(47, 2))])
	_pose(stage)
	stage.look(Vector2(49.0, 2.4), stage.turn, stage.zoom)


func step(stage, into: float, length: float) -> void:
	Place.light(stage, lerpf(HOURS.x, HOURS.y, into / length))
	while not _todo.is_empty() and into >= _todo[0][0] * BEAT:
		_todo.pop_front()[1].call()
	_pose(stage)


func _pose(stage) -> void:
	for name: String in AT:
		stage.mate(name, AT[name][0], AT[name][1], AT[name][2], AT[name][3])
