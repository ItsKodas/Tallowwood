class_name Hiding
extends RefCounted

# Finds out who can't be seen because something's in the way, so that whatever it is goes thin around them. Someone who's
# only partly covered stays that way. It looks along a few straight lines from each person to the camera.

# One person is looked for at a time, so a crowd takes no longer than one.
const LOOKS_EVERY := 0.1
const CLEARS_IN := 0.25
# How far towards the camera something can be and still cover anyone, and how far to the side. Trees are the tallest.
const REACH := 10.5
const ASIDE := 2.6
# On someone standing: how far to the right on the screen, and how high. Their head's first.
const STANDING := [Vector2(-0.11, 1.22), Vector2(0.11, 1.22), Vector2(-0.16, 0.82), Vector2(0.16, 0.82), Vector2(0.0, 0.42)]
const HEAD := 2
# How many of those have to be covered before anything goes thin. It stays thin until fewer than this many are.
const HIDDEN_FROM := 4
const HIDDEN_UNTIL := 3
# Something at least this high, standing in front of all of someone but their head, hides them too: the top of a head
# poking over tall shelves is no help finding yourself. A counter or a table never does, so serving stays plain.
const TALL := 1.5
# How high up a spot that's thinned over counts from: about a plan's, or a pointer's, worth.
const OVER_HIGH := 0.4
# Something that's not a person, as Wal's cab, is looked for at spots along it (see spots_along). Anything in front of even part
# of it goes thin once this many of them are covered, and stays thin until fewer than THING_HIDDEN_UNTIL are.
const THING_HIDDEN_FROM := 1
const THING_HIDDEN_UNTIL := 1
# What goes thin is what's between the camera and a thing's middle. A thing's own near side is too, so it's thinned from this
# far towards the camera instead, as far as a cab reaches that way, and never thins itself.
const THING_REACH := 1.7

# Each is called with a place on the map, and gives [[mesh, where it stands], ...] for what could cover someone there. A doorframe
# has true as well, because it only ever covers a face, and that's enough.
var _sources: Array[Callable] = []
# {player or thing: {"middle": Vector3, "is_hidden": bool, "share": float, "is_thing": bool}}
var _people := {}
var _turn := 0
var _wait := 0.0
# Spots the trees thin over as if someone were hidden there, after anyone who really is: from above, my jobs and the pointer.
var _over := []


func _init(sources: Array[Callable]) -> void:
	_sources = sources


func clear() -> void:
	_people.clear()
	Blocks.go_thin([])


# Someone's been renamed. Under the new name they're looked for again.
func forget(player: String) -> void:
	_people.erase(player)


# people is {player: where their spots are, from spots_on()}, and things the same for whatever else is looked for, from
# spots_along(), by names no player can have.
func step(seconds: float, people: Dictionary, things := {}) -> void:
	people = people.merged(things)
	for player in _people.keys():
		if not people.has(player):
			_people.erase(player)
	_wait -= seconds
	var names := people.keys()
	# Whoever's new is looked for straight away.
	for player in names:
		if not _people.has(player):
			_people[player] = {"middle": Vector3.ZERO, "is_hidden": false, "share": 0.0, "is_thing": things.has(player)}
			_people[player].is_hidden = is_hidden(people[player], false, _people[player].is_thing)
			_people[player].share = 1.0 if _people[player].is_hidden else 0.0
	if _wait <= 0.0 and not names.is_empty():
		_wait = LOOKS_EVERY / names.size()
		_turn = (_turn + 1) % names.size()
		var one: Dictionary = _people[names[_turn]]
		one.is_hidden = is_hidden(people[names[_turn]], one.is_hidden, one.is_thing)
	var hidden := []
	for player in names:
		var one: Dictionary = _people[player]
		one.middle = middle_of(people[player]) + (Iso.camera_basis().z * THING_REACH if one.is_thing else Vector3.ZERO)
		one.share = move_toward(one.share, 1.0 if one.is_hidden else 0.0, seconds / CLEARS_IN)
		if one.share > 0.0:
			hidden.append(Vector4(one.middle.x, one.middle.y, one.middle.z, one.share))
	for spot in _over:
		hidden.append(Vector4(spot.x, OVER_HIGH, spot.y, 1.0))
	Blocks.go_thin(hidden)


# Spots on the ground for the trees to thin over too, or [] for none.
func thin_over(spots: Array) -> void:
	_over = spots


# The spots on someone to look for. If they're lying down, high is how far up that is, and they lie across the screen.
static func spots_on(place: Vector2, high := -1.0) -> Array:
	var right := Iso.camera_basis().x
	return STANDING.map(func(spot: Vector2):
		var foot := Vector3(place.x, 0.0, place.y)
		return foot + right * spot.x + Vector3.UP * spot.y if high < 0.0 else foot + right * (spot.y - 0.7) + Vector3.UP * (high + 0.2))


# The spots on something long that's not a person, standing at place, facing along facing, long, wide and high: at its ends
# and middle, down each side, low down and higher up, and one on top. Its sides are looked at, not its middle, as that's what's
# seen round the edge of whatever's in front.
static func spots_along(place: Vector2, facing: float, long: float, wide: float, high: float) -> Array:
	var along := Vector2.from_angle(facing) * long
	var across := along.orthogonal().normalized() * wide
	var out := []
	for up in [0.1, 0.6]:
		for part in [-0.45, 0.0, 0.45]:
			for side in [-0.45, 0.45]:
				var at: Vector2 = place + along * part + across * side
				out.append(Vector3(at.x, high * up, at.y))
	out.append(Vector3(place.x, high, place.y))
	return out


static func middle_of(spots: Array) -> Vector3:
	return spots.reduce(func(sum, spot): return sum + spot, Vector3.ZERO) / spots.size()


func is_hidden(spots: Array, was_hidden: bool, is_thing := false) -> bool:
	var towards := Iso.camera_basis().z
	var middle := middle_of(spots)
	var covered := {}
	var framed := {}
	var by_tall := {}
	for source in _sources:
		for one in source.call(Vector2(middle.x, middle.z)):
			var shape: TriangleMesh = one[0].generate_triangle_mesh() if one[0] != null else null
			if shape == null:
				continue
			var inside: Transform3D = one[1].affine_inverse()
			var is_tall: bool = (one[1] * one[0].get_aabb()).end.y >= TALL
			for i in spots.size():
				if not (covered.has(i) and (one.size() < 3 or framed.has(i)) and (by_tall.has(i) or not is_tall)) and not shape.intersect_ray(inside * spots[i], inside.basis * towards).is_empty():
					covered[i] = true
					if is_tall:
						by_tall[i] = true
					if one.size() > 2 and one[2] and i < HEAD:
						framed[i] = true
			if covered.size() == spots.size() or framed.size() == HEAD:
				return true
	if is_thing:
		return covered.size() >= (THING_HIDDEN_UNTIL if was_hidden else THING_HIDDEN_FROM)
	if range(HEAD, spots.size()).all(func(i): return by_tall.has(i)):
		return true
	var heads := range(HEAD).filter(func(i): return covered.has(i)).size()
	if was_hidden:
		return heads > 0 and covered.size() >= HIDDEN_UNTIL
	return heads == HEAD and covered.size() >= HIDDEN_FROM


# Whether something standing here could cover someone there.
static func could_cover(here: Vector2, there: Vector2, aside := ASIDE) -> bool:
	var from_them := here - there
	var ahead := from_them.dot(-Iso.up())
	return ahead > -aside and ahead < REACH and absf(from_them.dot(Iso.right())) < aside


# Every cell where something could cover someone there.
static func cells_before(there: Vector2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	# From a little behind them to as far as anything reaches, on the camera's side, whichever way that is.
	var box := Rect2(there, Vector2.ZERO)
	for ahead in [-ASIDE, REACH]:
		for aside in [-ASIDE, ASIDE]:
			box = box.expand(there - Iso.up() * ahead + Iso.right() * aside)
	for x in range(floori(box.position.x), ceili(box.end.x)):
		for y in range(floori(box.position.y), ceili(box.end.y)):
			if could_cover(Vector2(x + 0.5, y + 0.5), there):
				out.append(Vector2i(x, y))
	return out
