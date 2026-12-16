extends "res://tests/helper.gd"

# What the morning does: rain, dry days, tanks and sprinklers.

const TILE := Vector2i(10, 10)


# The first [number, day, weather] of this kind, looking from day 3 on.
func find_day(kind: String) -> Array:
	for n in range(1, 200):
		for d in range(3, 40):
			var w := Weather.day_of(n, d)
			if w.kind == kind:
				return [n, d, w]
	return []


# A bare land on a day of this weather, near its end.
func on_a(kind: String, hour := 27.0) -> Dictionary:
	var found := find_day(kind)
	start([SAM, JO])
	clear_land()
	land.state.number = found[0]
	land.state.day = found[1]
	land.state.hour = hour
	land.today.been_here = [SAM, JO]
	return found[2]


# A crop that was watered the day before, so it's dry today unless something waters it.
func crop(cell: Vector2i, by := "", ready_in := 10) -> void:
	var soil := Garden.plant("radishes", land.state.day, by)
	soil.watered = land.state.day - 1
	soil.ready = land.state.day + ready_in
	land.change({"do": "soil", "cell": cell, "soil": soil})


func put(what: String, cell: Vector2i, extra := {}) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0}.merged(extra, true)})
	return id


func tank(cell: Vector2i, water: int, extra := {}) -> int:
	return put("tank", cell, {"water": water}.merged(extra, true))


func water_of(id: int) -> int:
	return land.state.builds[id].water


func test_a_dry_day_waits(t) -> void:
	on_a("clear")
	crop(TILE)
	var ready: int = land.state.soil[TILE].ready
	land.end_day()
	t.eq([land.state.soil[TILE].ready, land.state.soil[TILE].dry], [ready + 1, 1])


func test_a_watered_crop_goes_on(t) -> void:
	on_a("clear")
	crop(TILE)
	land.state.soil[TILE].watered = land.state.day
	var ready: int = land.state.soil[TILE].ready
	land.end_day()
	t.eq([land.state.soil[TILE].ready, land.state.soil[TILE].dry], [ready, 0])


func test_rain_waters_and_fills(t) -> void:
	on_a("showers")
	var day: int = land.state.day
	var gain := Water.tank_gain(land.state.number, day, 27.0)
	t.ok(gain > 0, "it rained")
	crop(TILE)
	land.state.soil[TILE].dry = 2
	var ready: int = land.state.soil[TILE].ready
	var low := tank(Vector2i(14, 10), 10)
	var nearly := tank(Vector2i(18, 10), 98)
	var roofed := tank(Vector2i(14, 14), 10)
	land.state.roofs[Vector2i(14, 14)] = {}
	land.state.roofs[Vector2i(16, 14)] = {}
	crop(Vector2i(16, 14))
	land.end_day()
	t.eq([land.state.soil[TILE].dry, land.state.soil[TILE].ready], [0, ready])
	t.eq(water_of(low), mini(10 + gain, 100))
	t.eq(water_of(nearly), 100)
	t.eq(water_of(roofed), 10, "under a roof")
	t.eq(land.state.soil[Vector2i(16, 14)].dry, 1, "so is the crop there")


func test_a_late_tank_counts_rain_after_it(t) -> void:
	var weather := on_a("showers")
	var spells: Array = weather.spells
	var late := tank(Vector2i(14, 10), 5, {"done_day": land.state.day, "done_hour": spells[spells.size() - 1].to})
	var early := tank(Vector2i(18, 10), 5, {"done_day": land.state.day - 1, "done_hour": 7.0})
	land.end_day()
	t.eq(water_of(late), 5, "nothing fell after it was done")
	t.eq(water_of(early), 5 + Water.tank_gain(land.state.number, land.state.day - 1, 27.0), "yesterday's counts the whole day")


func test_rain_after_bedtime_doesnt_count(t) -> void:
	var weather := on_a("showers")
	land.state.hour = weather.spells[0].from
	crop(TILE)
	var id := tank(Vector2i(14, 10), 5)
	land.end_day()
	t.eq(land.state.soil[TILE].dry, 1, "it waits")
	t.eq(water_of(id), 5)


func test_planter_away(t) -> void:
	on_a("clear")
	var number: int = land.state.number
	var day: int = land.state.day
	crop(TILE, JO)
	var ready: int = land.state.soil[TILE].ready
	for i in 7:
		land.state.number = number
		land.state.day = day
		land.today.been_here = [SAM]
		land.end_day()
	t.eq([land.state.soil[TILE].dry, land.state.soil[TILE].get("dead", false), land.state.soil[TILE].ready], [0, false, ready + 7], "Jo was away")
	var seen := on_a("clear")
	number = land.state.number
	day = land.state.day
	crop(TILE, JO)
	crop(Vector2i(12, 10))
	for i in 7:
		land.state.number = number
		land.state.day = day
		land.end_day()
	t.ok(Garden.is_dead(land.state.soil[TILE]), "Jo was here")
	t.ok(Garden.is_dead(land.state.soil[Vector2i(12, 10)]), "nobody's crop")


func ring(sprinkler: Vector2i) -> void:
	for offset in Water.SPRINKLES:
		crop(sprinkler + offset)


func test_sprinklers(t) -> void:
	on_a("clear")
	var day: int = land.state.day
	put("sprinkler", Vector2i(20, 10))
	ring(Vector2i(20, 10))
	var small := tank(Vector2i(24, 10), 5)
	land.end_day()
	for i in Water.SPRINKLES.size():
		var soil: Dictionary = land.state.soil[Vector2i(20, 10) + Water.SPRINKLES[i]]
		t.eq(soil.watered == day + 1, i < 5, "tile %d" % i)
	t.eq(water_of(small), 0)
	# With a second tank in reach, all of them.
	on_a("clear")
	day = land.state.day
	put("sprinkler", Vector2i(20, 10))
	ring(Vector2i(20, 10))
	small = tank(Vector2i(24, 10), 5)
	var big := tank(Vector2i(20, 14), 100)
	land.end_day()
	var all := Water.SPRINKLES.all(func(o: Vector2i) -> bool: return land.state.soil[Vector2i(20, 10) + o].watered == day + 1)
	t.ok(all, "all 12")
	t.eq([water_of(small), water_of(big)], [0, 93])


func test_sprinklers_skip_and_share(t) -> void:
	on_a("clear")
	var day: int = land.state.day
	put("sprinkler", Vector2i(20, 10))
	var growing := Vector2i(20, 9)
	crop(growing)
	var ripe := Vector2i(19, 10)
	crop(ripe, "", 0)
	var dead := Vector2i(21, 10)
	crop(dead)
	land.state.soil[dead].dead = true
	var bare := Vector2i(20, 11)
	land.change({"do": "soil", "cell": bare, "soil": Garden.BARE})
	var far := Vector2i(20, 14)
	crop(far)
	var id := tank(Vector2i(24, 10), 50)
	land.end_day()
	t.eq(land.state.soil[growing].watered, day + 1)
	for cell in [ripe, dead, far]:
		t.ok(land.state.soil[cell].watered < day + 1, "not %s" % cell)
	t.eq(land.state.soil[bare], Garden.BARE)
	t.eq(water_of(id), 49)
	# Unfinished.
	on_a("clear")
	put("sprinkler", Vector2i(20, 10), {"left": 2})
	crop(growing)
	id = tank(Vector2i(24, 10), 50)
	land.end_day()
	t.eq(water_of(id), 50)
	# Two overlapping sprinklers.
	on_a("clear")
	put("sprinkler", Vector2i(20, 10))
	put("sprinkler", Vector2i(23, 10))
	var cells := {}
	for centre in [Vector2i(20, 10), Vector2i(23, 10)]:
		for offset in Water.SPRINKLES:
			cells[centre + offset] = true
	for cell in cells:
		crop(cell)
	id = tank(Vector2i(24, 12), 100)
	land.end_day()
	t.ok(cells.size() < 24, "they overlap")
	t.eq(water_of(id), 100 - cells.size())
	# The lower id draws first, wherever it is.
	on_a("clear")
	day = land.state.day
	put("sprinkler", Vector2i(24, 10))
	put("sprinkler", Vector2i(20, 10))
	crop(Vector2i(24, 9))
	crop(Vector2i(20, 9))
	id = tank(Vector2i(22, 12), 1)
	land.end_day()
	t.eq(land.state.soil[Vector2i(24, 9)].watered, day + 1, "the first sprinkler")
	t.ok(land.state.soil[Vector2i(20, 9)].watered < day + 1, "the second finds it dry")
	t.eq(water_of(id), 0)


func test_one_change_for_the_garden(t) -> void:
	on_a("showers")
	crop(TILE)
	put("sprinkler", Vector2i(20, 10))
	crop(Vector2i(20, 9))
	var id := tank(Vector2i(24, 10), 10)
	land.take_changes()
	var copy := land.state.duplicate(true)
	land.end_day()
	var gardens := 0
	var morning := -1
	var all := land.take_changes()
	for i in all.size():
		if all[i].do == "garden":
			gardens += 1
			t.ok(morning < 0, "before the morning")
		elif all[i].do == "morning":
			morning = i
	t.eq(gardens, 1)
	for one in all:
		Homestead.apply(copy, one)
	t.ok(copy.soil == land.state.soil, "same soil")
	t.eq(copy.builds[id].water, water_of(id))


func test_sprinklers_read_the_morning_after(t) -> void:
	on_a("clear")
	var day: int = land.state.day
	put("sprinkler", Vector2i(20, 10))
	var id := tank(Vector2i(24, 10), 50)
	# Ripe tomorrow without a drink: nothing to water.
	crop(Vector2i(20, 9), "", 1)
	land.state.soil[Vector2i(20, 9)].watered = day
	# Dry and due tomorrow: waits a day, so it's growing tomorrow and gets watered.
	crop(Vector2i(19, 10), "", 1)
	# Dies tonight.
	crop(Vector2i(21, 10))
	land.state.soil[Vector2i(21, 10)].dry = Water.DIES_AT - 1
	land.end_day()
	t.eq(land.state.soil[Vector2i(20, 9)].watered, day, "ripe tomorrow gets none")
	var waiting: Dictionary = land.state.soil[Vector2i(19, 10)]
	t.eq([waiting.ready, waiting.watered], [day + 2, day + 1], "waited, then watered")
	t.ok(Garden.is_dead(land.state.soil[Vector2i(21, 10)]), "died")
	t.ok(land.state.soil[Vector2i(21, 10)].watered < day + 1, "and gets nothing")
	t.eq(water_of(id), 49, "only the one drink")


func test_an_unfinished_tank_gains_nothing(t) -> void:
	on_a("showers")
	var id := tank(Vector2i(14, 10), 5, {"left": 2})
	land.end_day()
	t.eq(water_of(id), 5)
