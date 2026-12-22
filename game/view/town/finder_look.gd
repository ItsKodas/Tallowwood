class_name FinderLook
extends Node3D

# Bert or Glenys, coming along with a flashlight for whoever's still out at three in the morning. See Finding: they walk as it says,
# and everyone lying in the same place sees the same.

# Strangers' soft shades, as TownFolk's.
const GLENYS := {"gender": "female", "skin": "bronze", "build": "larger", "height": "middle", "hair": "short_curly", "hair_color": "grey",
	"hat": "cap", "top": "hivis", "color": "denim", "pants": "cargo", "pants_color": "charcoal", "shoes": "boots", "shoe_color": "tan"}
const LIT := {"item": "flashlight", "lit": true}

# One for each scene where I am, null until they're dressed and there.
var _people: Array = []


static func look_of(by: String) -> Dictionary:
	return Looks.filled(GLENYS if by == Finding.BY[Mine.IN_MINE] else TownFolk.LOOKS[TownFolk.BERT])


# Once a frame while it's on: these scenes, all where I am, this long after they began. A shape's made a frame until they're dressed.
func show_scenes(scenes: Array, since: float, seconds: float) -> void:
	if _people.size() != scenes.size():
		put_away()
		_people.resize(scenes.size())
	for i in scenes.size():
		var look := look_of(scenes[i].by)
		if not PersonLook.is_ready(look):
			PersonLook.make_one(look)
			return
		var now := Finding.finder_at(scenes[i], since)
		if now.is_empty():
			continue
		if _people[i] == null:
			var person := Person.new()
			person.visible = false
			person.wear(look)
			person.hold_off(LIT)
			add_child(person)
			_people[i] = person
		_people[i].stand_at(now.at, now.facing, seconds)


func put_away() -> void:
	for person: Person in _people:
		if person != null:
			person.queue_free()
	_people.clear()


# Everyone who's there: {at, way}, their spot and the way their light points.
func beams() -> Array:
	return _people.filter(func(person): return person != null).map(func(person: Person) -> Dictionary:
		return {"at": Vector2(person.position.x, person.position.z), "way": Vector2.from_angle(person.aim())})


# Where to write over one of them, or null while they're not there.
func above(i: int) -> Variant:
	return _people[i].above_head() if i < _people.size() and _people[i] != null else null
