class_name ParkingPanel
extends ChunkyPanel

# A parking bay: who may park in it.

signal closed

const WIDTH := 420.0
const ABOUT := "Drivers take the smallest free bay that's theirs, nearest what they came for. With every bay full, they stop by the road where nothing's built close behind."

var id: int
var _rows := {}
var _kind := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _room := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)


func _init(build_id: int) -> void:
	id = build_id
	var list := Chunky.stack([], 6)
	for setting in Parking.SETTINGS:
		if setting == "big_rigs" and Session.state.builds[id].what != "long_bay":
			continue
		_rows[setting] = ChunkyButton.new([{"words": Parking.NAMES[setting]}], func(): Session.ask("parking", {"id": id, "parks": setting}))
		_rows[setting].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(_rows[setting])
	var close := ChunkyButton.new([{"words": "Done"}, {"key": "E"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	super([Chunky.label("Who parks here?", Chunky.TITLE), _kind, Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), list, _room, close])
	refresh()


func refresh() -> void:
	if not Session.state.builds.has(id):
		closed.emit()
		return
	var bay: Dictionary = Session.state.builds[id]
	for setting in _rows:
		_rows[setting].is_main = Parking.setting(bay) == setting
	_kind.text = "%s. %s" % [Things.BUILDS[bay.what].name, Parking.kind_words(bay)]
	_room.text = Parking.NO_PALLET if Parking.setting(bay) == "deliveries" and not Orders.has_pallet_room(Session.state, bay) else ""
