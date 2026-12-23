class_name FinderLook
extends Node3D

# Bert or Glenys, coming along with a flashlight for whoever's still out at three in the morning. See Finding: they walk as it says,
# and everyone found together sees the same.

# Strangers' soft shades, as TownFolk's. Glenys has the place next door to the mine, and keeps an eye on it.
const GLENYS := {"gender": "female", "skin": "bronze", "build": "larger", "height": "middle", "hair": "short_curly", "hair_color": "grey",
	"hat": "widebrim", "top": "flannel", "color": "green", "pants": "cargo", "pants_color": "charcoal", "shoes": "boots", "shoe_color": "tan"}
const LIT := {"item": "flashlight", "lit": true}

# Null until they're dressed and there.
var _person: Person = null


static func look_of(by: String) -> Dictionary:
	return Looks.filled(GLENYS if by == Finding.BY[Mine.IN_MINE] else TownFolk.LOOKS[TownFolk.BERT])


# Once a frame while I'm in a scene, this long after it began. A shape's made a frame until they're dressed.
func show_scene(scene: Dictionary, since: float, seconds: float) -> void:
	var look := look_of(scene.by)
	if not PersonLook.is_ready(look):
		PersonLook.make_one(look)
		return
	var now := Finding.finder_at(scene, since)
	if now.is_empty():
		return
	if _person == null:
		_person = Person.new()
		_person.visible = false
		_person.wear(look)
		_person.hold_off(LIT)
		add_child(_person)
	_person.stand_at(now.at, now.facing, seconds)


func put_away() -> void:
	if _person != null:
		_person.queue_free()
		_person = null


# Where they are and the way their light points, {at, way}, or {} while they're not there.
func beam() -> Dictionary:
	return {} if _person == null else {"at": Vector2(_person.position.x, _person.position.z), "way": Vector2.from_angle(_person.aim())}


# Where to write over them, or null.
func above() -> Variant:
	return null if _person == null else _person.above_head()
