extends "res://tools/trailer/scene.gd"

# A building goes up a piece at a time, over one day: the floor, the walls, what's inside, then the roof. The pieces go in on the
# song's beats.

const Place := preload("res://tools/trailer/place.gd")
const Cut := preload("res://tools/trailer/cut.gd")
const BEAT := Cut.BAR / 4.0
# In beats: when each part starts and how long each goes for. The last beats are for looking at it.
const FLOOR := Vector2(0.0, 2.0)
const WALLS := Vector2(2.0, 8.0)
const INSIDE := 10.0
const ROOF := 11.0
const LAMPS := 12.0
# The day goes by as they build.
const HOURS := Vector2(8.0, 16.8)
# What each of them does, as Place.act has it, but in beats. They're by whatever's going up.
const DOES := {
	"Jo": [[0.0, Vector2(48.2, 6.2), PI / 2.0, "", "hammer"], [2.8, Vector2(47.3, 4.9), PI, "", "hammer"], [4.6, Vector2(48.6, 2.2), PI / 2.0, "", "hammer"]],
	"Bec": [[0.0, Vector2(50.8, 6.2), PI / 2.0, "", "hammer"], [2.8, Vector2(51.7, 4.9), 0.0, "", "hammer"], [4.6, Vector2(50.6, 2.2), PI / 2.0, "", "hammer"]],
	"Sam": [[0.0, Vector2(44.6, 3.6), 0.0, "planks", ""], [0.4, Vector2(53.9, 2.2), PI / 2.0, "planks", ""], [7.4, Vector2(54.0, 4.6), PI, "", "hammer"]],
	"Tom": [[0.0, Vector2(43.2, 3.6), 0.0, "planks", ""], [3.0, Vector2(45.0, 3.6), 0.0, "planks", ""], [5.4, Vector2(46.4, 2.2), PI / 2.0, "", "hammer"]],
}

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
	_pose(stage, 0.0)
	stage.look(Vector2(49.0, 2.4), stage.turn, stage.zoom)


func step(stage, into: float, length: float) -> void:
	Place.light(stage, lerpf(HOURS.x, HOURS.y, into / length))
	while not _todo.is_empty() and into >= _todo[0][0] * BEAT:
		_todo.pop_front()[1].call()
	_pose(stage, into)


func _pose(stage, into: float) -> void:
	for name: String in DOES:
		Place.act(stage, name, DOES[name].map(func(one: Array) -> Array: return [one[0] * BEAT] + one.slice(1)), into)
