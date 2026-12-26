class_name RoofCard
extends ChunkyPanel

# Just above the tray, where the Pipes card goes, while a closed-in building's roof is being chosen. Whatever's picked shows on the
# building itself straight away, before it's paid for. It goes away once the roof's on, or off.

signal closed

# Wide enough that the words are hardly ever more than two lines.
const WIDTH := 440.0
const OPENED_UP := "There's a gap in the walls. Close it to change the roof, or take the roof off."
const SAME_TURNED := "This shape looks the same both ways"
const GOES_GREEN := " Copper goes brown, then green."
# Where to get copper sheets. Everyone knows where planks and bricks come from by now.
const MADE_AT := ". Made at a workbench"

# A tile of the building.
var at: Vector2i
# The whole building, as {cell: true}, or what's under its roof while a wall's out.
var cells := {}
var _houses: Houses
# Gives how many of something I have, on me and nearby.
var _has: Callable
var _look := {"what": "gable", "of": "planks", "turn": 0}
var _designs := {}
var _covers := {}
# The floor and design that _is_same_turned was last worked out for.
var _turned_for := []
var _is_same_turned := false
# Asked the host, and not heard back.
var _is_asking := false
var _about := Chunky.paragraph(" ", WIDTH)
var _cost := Chunky.label("")
var _turn := ChunkyButton.new([{"words": "Turn it"}, Keys.part("turn")], turn_it)
var _put_on := ChunkyButton.new([{"words": "Put it on"}], func(): _ask("roof", _look), true)
var _take_off := ChunkyButton.new([{"words": "Take it off"}], func(): _ask("unroof"))
# Everything that's only there while it can have a roof.
var _choices := []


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
		_covers[of] = ChunkyButton.new([{"words": Roofs.COVERS[of]}], _pick.bind({"of": of}))
	var close := ChunkyButton.new([{"key": "Esc"}], func(): closed.emit())
	close.tooltip_text = "Close"
	var shapes := Chunky.row(_designs.values() + [_turn])
	# What it's made of on the left, and what to do about it on the right.
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices = [_cost, shapes, _put_on] + _covers.values()
	super([Chunky.stack([_about, _cost], 2), shapes, Chunky.row(_covers.values() + [space, _put_on, _take_off, close])], 10.0, 8)
	refresh()


# For the guide to point at.
func put_on_button() -> ChunkyButton:
	return _put_on


func turn_it() -> void:
	if _turn.disabled or not _turn.is_visible_in_tree():
		return
	_pick({"turn": posmod(_look.turn + 1, Roofs.DESIGNS[_look.what].turns)})


func _pick(change: Dictionary) -> void:
	_look.merge(change, true)
	refresh()


# What it asks is tagged with, so an answer for a building I've since clicked away from doesn't close this one.
func tag() -> String:
	return "roof:%d:%d" % [at.x, at.y]


func _ask(action: String, args := {}) -> void:
	_is_asking = true
	refresh()
	if not Session.ask(action, {"at": at}.merged(args), tag()):
		_is_asking = false
		refresh()


# The host's answer: "" once it's done. The news says why not, and it stays up to try something else.
func hear(why: String) -> void:
	_is_asking = false
	if why == "":
		closed.emit()
	else:
		refresh()


# Someone may have just knocked a wall out.
func refresh() -> void:
	var building := Roofs.building(Session.state, at)
	var has_roof: bool = Session.state.roofs.has(at)
	cells = building if not building.is_empty() else Roofs.under(Session.state, at)
	if cells.is_empty():
		closed.emit()
		return
	# With a wall out, all that can be done is take it off.
	for part in _choices:
		part.visible = not building.is_empty()
	_take_off.visible = has_roof
	_take_off.disabled = _is_asking
	if building.is_empty():
		_houses.preview = {}
		_about.text = OPENED_UP
		return
	for what in _designs:
		_designs[what].is_main = what == _look.what
	for of in _covers:
		_covers[of].is_main = of == _look.of
	# Copper only shows once there's a way to have some, or it's there already.
	_covers[Roofs.COPPER].visible = _look.of == Roofs.COPPER or Unlocks.is_open(Session.state, Roofs.COPPER) or _has.call(Roofs.COPPER) > 0
	_about.text = Roofs.DESIGNS[_look.what].about + (GOES_GREEN if _look.of == Roofs.COPPER else "")
	var others := {}
	for cell in cells:
		if Session.state.roofs.has(cell) and Session.state.roofs[cell].by != Session.me:
			others[Session.state.roofs[cell].by] = true
	if not others.is_empty():
		_about.text += " It takes the place of the roof %s put on." % " and ".join(others.keys())
	if _turned_for != [cells, _look.what]:
		_turned_for = [cells, _look.what]
		_is_same_turned = RoofLook.is_same_turned(cells, _look.what)
	_turn.disabled = _is_same_turned
	_turn.tooltip_text = SAME_TURNED if _is_same_turned else ""
	var cost := Roofs.cost(Session.state, cells, _look.of)
	var short := Carpentry.still_needs(cost.needs, _has)
	# Two halves turned different ways are drawn as two roofs, so putting it on still joins them up.
	var turns := {}
	for cell in cells:
		turns[Session.state.roofs.get(cell, {}).get("turn")] = true
	var is_any_turn := _is_same_turned and turns.size() == 1
	var is_same: bool = cells.keys().all(func(cell): return _look.keys().all(func(field): return field == "turn" and is_any_turn or Session.state.roofs.get(cell, {}).get(field) == _look[field]))
	var takes: int = cost.needs.get(_look.of, 0)
	_cost.text = "That's the one it has" if is_same else "Nothing more to pay" if takes == 0 else "Takes %s. You have %d" % [Things.some(_look.of, takes), _has.call(_look.of)]
	if _look.of == Roofs.COPPER and short != "" and not is_same:
		_cost.text += MADE_AT
	_put_on.disabled = is_same or short != "" or _is_asking
	# What's already on there shows as it is.
	_houses.preview = {} if is_same else _look.merged({"cells": cells})
