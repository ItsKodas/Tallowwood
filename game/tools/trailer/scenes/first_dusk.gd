extends "res://tools/trailer/scene.gd"

# The first dusk, about six: the little stall is finished and open, with food in the fridge. A car pulls in and its driver
# comes to the counter. One mate is at the prep table, one serves at the counter, and a traveller who stopped for a rest
# cooks on the barbecue out front. The travellers are the traffic sim's own: a hungry driver from add_hungry, who queues at
# the open counter as any would, and a resting one who goes to the barbecue as any might.

const Place := preload("res://tools/trailer/place.gd")

const HOUR := 18.0
# Somewhere for travellers to sit, out by the barbecue, by a fire: the rest board on the sign only opens with a good seat.
const BENCH := Vector2i(49, 4)
const CAMPFIRE := Vector2i(50, 6)
# The cars are steered with the game's own No parking marks while they choose where to stop, and the marks are gone before
# the shot: the resting one stops past the barbecue it's going to cook on, and the hungry one in front of the stall, both
# clear of the sign. Columns along the road, from and to.
const RESTING_KEPT_CLEAR := Vector2i(28, 50)
const HUNGRY_KEPT_CLEAR := Vector2i(28, 40)
# The traffic's dice, so every take is the same.
const LUCK := 7
const FIRST_ID := 4100
# Seconds of the game run before the shot, at most, to get the travellers there.
const FRAME := 1.0 / 30.0
const MOST_BEFORE := 90.0
# How long before the shot starts the hungry driver began pulling in.
const PULLED_IN := 0.6
# How long whoever's at the counter takes to hand it over once it's ordered.
const SERVES_AFTER := 0.9

# Inside the stall: Jo serves, Bec makes food, Sam has plates from the fridge ready for Jo, Tom leans by the window,
# talking to Jo.
const BEC := Vector2(42.95, 4.45)
const SAM := Vector2(45.05, 4.4)
const TOM := Vector2(42.75, 3.55)
const PLATES := ["garden_salad", "fruit_cup"]
# Inside the stall, so its roof and front wall make way as they do for whoever's in it.
const CAMERA := Vector2(45.6, 3.4)

var _counter := 0
var _ordered_at := -1.0


func setup(stage) -> void:
	stage.weather("clear")
	stage.look(CAMERA, stage.turn, stage.zoom)
	Place.clear_yard()
	Place.build_all(stage)
	Place.stock()
	_counter = Place.find("counter")
	Session.world.set_build(Place.find("sign"), {"rests": true})
	stage.put("bench", BENCH)
	stage.put("campfire", CAMPFIRE)
	Session.world.set_person("Jo", {"plates": PLATES.duplicate()})
	# Sam's taken the next ones out of the fridge for Jo.
	Session.world.set_person("Sam", {"plates": PLATES.duplicate()})
	_pose(stage)
	var traffic: Traffic = Session.world.traffic
	# These are traffic.gd's own private fields, which the trailer sets directly: _luck (its dice), _next_id, and _until_next
	# and _until_hungry (the time to the next car of each kind).
	traffic._luck.seed = LUCK
	traffic._next_id = FIRST_ID
	# Only the travellers this shot is about.
	traffic._until_next = [1e9, 1e9]
	traffic._until_hungry = 1e9
	traffic.grill_odds = 1.0
	stage.hour(HOUR - 0.4)
	# A traveller stops for a rest and starts cooking.
	_keep_clear(RESTING_KEPT_CLEAR)
	var resting := traffic.add(true, "car")
	resting.merge({"rests": true, "wants": []}, true)
	_run(stage, func(): return traffic.shoppers.any(func(one): return one.doing == "grilling"))
	# Then a hungry driver, who's pulling in as the shot starts.
	_keep_clear(RESTING_KEPT_CLEAR, false)
	_keep_clear(HUNGRY_KEPT_CLEAR)
	var hungry := traffic.add_hungry(Place.MENU)
	_run(stage, func(): return hungry.doing == Traffic.PULLING_IN)
	_keep_clear(HUNGRY_KEPT_CLEAR, false)
	var left := {"seconds": PULLED_IN}
	_run(stage, func():
		left.seconds -= FRAME
		return left.seconds <= 0.0)
	stage.hour(HOUR)
	# What the run did reaches the screen on the first frame.
	Session.traffic_moved.emit(traffic.packed())


func step(stage, into: float, _length: float) -> void:
	_pose(stage)
	var ticket: Variant = Session.state.builds[_counter].get("ticket")
	if ticket == null:
		_ordered_at = -1.0
		return
	if _ordered_at < 0.0:
		_ordered_at = into
	elif into - _ordered_at >= SERVES_AFTER and Session.world.kitchen.serve("Jo", _counter) == "":
		_ordered_at = -1.0


func _pose(stage) -> void:
	var counter: Dictionary = Session.state.builds[_counter]
	var behind := Dishes.behind(Session.state, counter)
	stage.mate("Jo", behind, -PI / 2.0, "", "")
	stage.mate("Bec", BEC, PI / 2.0, "lettuces", "")
	stage.mate("Sam", SAM, PI / 2.0, "", "")
	stage.mate("Tom", TOM, (behind - TOM).angle(), "", "")


func _keep_clear(columns: Vector2i, is_on := true) -> void:
	Session.world.change({"do": "no_parking", "by": Session.me, "from": columns.x, "to": columns.y, "is_on": is_on})


# The game, run on for a while before the shot, until it's true. The mates stand where they are the whole time.
func _run(_stage, until: Callable) -> void:
	var ran := 0.0
	while ran < MOST_BEFORE and not until.call():
		Session.world.tick(FRAME)
		ran += FRAME
	if ran >= MOST_BEFORE:
		push_warning("The first dusk's travellers took too long to get there.")
