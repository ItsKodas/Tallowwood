class_name RoofPanel
extends ChunkyPanel

# Choosing a roof for a closed-in building. Whatever's picked shows on the building itself straight away, before it's paid for.

signal closed

const WIDTH := 250.0

# A tile of the building.
var at: Vector2i
var _houses: Houses
# Gives how many of something I have, on me and nearby.
var _has: Callable
var _look := {"what": "gable", "of": "planks", "turn": 0}
var _designs := {}
var _covers := {}
var _about := Chunky.paragraph(" ", WIDTH, Brush.WORDS - 1, Chunky.FAINT)
var _cost := Chunky.label("")
var _turn := ChunkyButton.new([{"words": "Turn it"}, {"key": "R"}])
var _put_on := ChunkyButton.new([{"words": "Put it on"}], Callable(), true)
var _take_off := ChunkyButton.new([{"words": "Take the roof off"}])


func _init(cell: Vector2i, houses: Houses, has: Callable) -> void:
	at = cell
	_houses = houses
	_has = has
	var now: Dictionary = Session.state.roofs.get(at, {})
	for field in _look:
		_look[field] = now.get(field, _look[field])
	for what in Roofs.DESIGNS:
		_designs[what] = ChunkyButton.new([{"words": Roofs.DESIGNS[what].name}], _pick.bind({"what": what, "turn": 0}))
	for of in Roofs.COVERS:
		_covers[of] = ChunkyButton.new([{"icon": of}, {"words": Roofs.COVERS[of]}], _pick.bind({"of": of}))
	var designs := _designs.values()
	_turn.pressed.connect(turn_it)
	_put_on.pressed.connect(func(): Session.ask("roof", {"at": at}.merged(_look)))
	_take_off.pressed.connect(func(): Session.ask("unroof", {"at": at}))
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "E"}], func(): closed.emit())
	super([Chunky.label("Choose a roof", Chunky.TITLE), Chunky.row(designs.slice(0, 2)), Chunky.row(designs.slice(2)), _about, Chunky.row(_covers.values()), _turn, _cost, Chunky.row([_put_on, close]), _take_off])
	refresh()


func _exit_tree() -> void:
	_houses.preview = {}


func turn_it() -> void:
	_pick({"turn": posmod(_look.turn + 1, Roofs.DESIGNS[_look.what].turns)})


func _pick(change: Dictionary) -> void:
	_look.merge(change, true)
	refresh()


# Someone may have just knocked a wall out.
func refresh() -> void:
	var cells := Roofs.building(Session.state, at)
	if cells.is_empty():
		closed.emit()
		return
	for what in _designs:
		_designs[what].is_main = what == _look.what
	for of in _covers:
		_covers[of].is_main = of == _look.of
	_about.text = Roofs.DESIGNS[_look.what].about
	_turn.visible = Roofs.DESIGNS[_look.what].turns > 1
	var cost := Roofs.cost(Session.state, cells, _look.of)
	var short := Carpentry.still_needs(cost.needs, _has)
	var is_same: bool = cells.keys().all(func(cell): return _look.keys().all(func(field): return Session.state.roofs.get(cell, {}).get(field) == _look[field]))
	_cost.text = "That's the one it has" if is_same else short if short != "" else "Takes %s" % Things.some(_look.of, cost.needs[_look.of]) if cost.needs.has(_look.of) else "Nothing more to pay"
	_put_on.disabled = is_same or short != ""
	_take_off.visible = Session.state.roofs.has(at)
	_houses.preview = _look.merged({"cells": cells})
