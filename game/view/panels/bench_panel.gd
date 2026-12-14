class_name BenchPanel
extends ChunkyPanel

# What a workbench makes, how many of each I have close by, and a button for more.

signal closed

const WIDTH := 430.0
const ABOUT := "Buildings are made of planks and bricks. This uses what you're carrying, then storage nearby. " + Clicks.HINT + "."

var id: int
var _rows := {}


func _init(build_id: int) -> void:
	id = build_id
	var list := Chunky.stack([], 6)
	for item in Things.RECIPES:
		list.add_child(_row(item))
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "E"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	super([Chunky.label(Things.BUILDS.workbench.name, Chunky.TITLE), Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), list, close])
	refresh()


func _row(item: String) -> Control:
	var recipe: Dictionary = Things.RECIPES[item]
	var out := {"has": Chunky.label("", Brush.WORDS - 1, Chunky.FAINT), "button": ChunkyButton.new([{"words": "Make"}])}
	out.button.pressed.connect(func(): Session.ask("make", {"id": id, "item": item, "many": Clicks.at_press()}))
	out.button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.button.tooltip_text = Clicks.HINT if item != Things.HAMMER else "One each"
	var goods: Array = recipe.takes.keys().map(func(one): return Things.some(one, recipe.takes[one]))
	var makes := "a hammer" if item == Things.HAMMER else Things.some(item, recipe.gives)
	var words := Chunky.stack([Chunky.label(Things.ITEMS[item].name if item != Things.HAMMER else "Hammer"), Chunky.label("%s makes %s" % [" and ".join(goods), makes], Brush.WORDS - 1, Chunky.FAINT)], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.has.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var icon := ChunkyLine.new([{"icon": item}])
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rows[item] = out
	var row := Chunky.row([icon, words, out.has, out.button], 10)
	row.custom_minimum_size.x = WIDTH
	return row


# Someone may have just taken it down.
func refresh() -> void:
	if not Session.state.builds.has(id):
		return
	for item in _rows:
		if item == Things.HAMMER:
			var has_one: bool = Session.state.people[Session.me].get("has_hammer", false)
			_rows[item].has.text = "You have one" if has_one else ""
			_rows[item].button.visible = not has_one
		else:
			_rows[item].has.text = "%d here" % Homestead.has_of(Session.state, Session.me, Plot.middle(Plot.area(Session.state.builds[id])), item)
