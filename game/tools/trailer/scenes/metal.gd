extends "res://tools/trailer/scene.gd"

# Late in the day at the furnace and the anvil: scrap coming apart, bars being poured, and a rough pickaxe being worked on the anvil. All
# of it's the game's own work, so it says no to anything a player couldn't do.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 19.3
const TOOL := "rough_pickaxe"

var _into := 0.0
var _poured := 0


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	Place.light(stage, HOUR)
	var world: Homestead = Session.world
	var furnace: int = Place.all_of("furnace")[0]
	var bay: int = Place.all_of(Scrap.BAY)[0]
	world.set_build(furnace, {"pot": {"item": Smelting.BARS, "bars": 4, "melted": Smelting.QUARTERS}, "bars_of": Smelting.BARS, "moulds": []})
	world.set_build(stage.put("forge", Vector2i(14, 6)), {"fire": 6})
	for cell: Vector2i in [Vector2i(7, 6), Vector2i(16, 6), Vector2i(13, 10)]:
		stage.put("lantern", cell)
	for n in 3:
		world.scrapping.put(9000 + n, "ute")
	var bar: Array = Session.state.people.Jo.bar.duplicate()
	bar[8] = {"item": TOOL, "count": 1}
	world.set_person("Jo", {"bar": bar})
	_pose(stage)
	_check(world.furnaces.start("Tom", furnace))
	_check(world.anvils.start("Jo", Place.all_of("anvil")[0], TOOL))
	_check(world.scrapping.start("Bec", bay))
	stage.look(Vector2(13.0, 7.8), stage.turn, stage.zoom)


func step(stage, into: float, _length: float) -> void:
	_into = into
	_pose(stage)
	# A mould filled every second beat, which is about as fast as the game lets anyone pour.
	if into >= _poured * 1.2:
		_poured += 1
		_check(Session.world.furnaces.pour("Tom", Place.all_of("furnace")[0]))


func _pose(stage) -> void:
	stage.mate("Tom", Vector2(12.0, 7.4), PI / 2.0, "", "bellows")
	stage.mate("Jo", Vector2(14.5, 7.4), PI / 2.0, "", "mallet")
	stage.mate("Bec", Vector2(9.0, 7.4), PI / 2.0, "", "spanner")
	stage.mate("Sam", Vector2(18.6 - _into * 1.1, 7.6), PI, "copper_bars", "")


func _check(why: String) -> void:
	if why != "":
		push_error("The trailer's metalwork didn't work: %s" % why)
