class_name BenchPanel
extends ChunkyPanel

# What a workbench makes, how many of each I have close by, and a button for more.

signal closed

const WIDTH := 430.0
const PLANS_SHOWN := 3
const ABOUT := "Buildings are made of planks and bricks. This uses what you're carrying, then storage nearby. " + Clicks.HINT + "."

var id: int
var _rows := {}
# What the plans still take.
var _needs := Chunky.stack([], 6)
var _last_needs := []


func _init(build_id: int) -> void:
	id = build_id
	var list := Chunky.stack([], 6)
	for item in Things.RECIPES:
		list.add_child(_row(item))
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "E"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	super([Chunky.label(Things.BUILDS.workbench.name, Chunky.TITLE), Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), list, _needs, close])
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


# What I can build with here, which is what the bench uses too.
func _has(item: String) -> int:
	return Homestead.has_of(Session.state, Session.me, Plot.middle(Plot.area(Session.state.builds[id])), item)


# The biggest buildings that aren't finished, each with a button for what's missing.
func _show_needs() -> void:
	var plans := Carpentry.still_needed(Session.state).slice(0, PLANS_SHOWN)
	var has := {}
	for item in Things.RECIPES:
		has[item] = _has(item)
	if _last_needs == [plans, has]:
		return
	_last_needs = [plans, has]
	for row in _needs.get_children():
		_needs.remove_child(row)
		row.queue_free()
	for plan in plans:
		var goods: Array = plan.needs.keys().map(func(item): return Things.some(item, plan.needs[item]))
		var lots := {}
		var uses := []
		for item in plan.needs:
			var short: int = plan.needs[item] - has.get(item, 0)
			if short > 0:
				lots[item] = ceili(float(short) / Things.RECIPES[item].gives)
				for from in Things.RECIPES[item].takes:
					uses.append(Things.some(from, Things.RECIPES[item].takes[from] * lots[item]))
		var words := Chunky.stack([
			Chunky.label("Building plan, %d by %d" % [plan.size.x, plan.size.y]),
			Chunky.label("Still needs %s. %s" % [" and ".join(goods), "You have enough" if lots.is_empty() else "Uses %s" % " and ".join(uses)], Brush.WORDS - 1, Chunky.FAINT)], 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := ChunkyButton.new([{"words": "Make it all"}], func():
			for item in lots:
				Session.ask("make", {"id": id, "item": item, "many": mini(lots[item], Carpentry.MOST_MADE)}))
		button.visible = not lots.is_empty()
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_needs.add_child(Chunky.row([words, button], 10))


# Someone may have just taken it down.
func refresh() -> void:
	if not Session.state.builds.has(id):
		return
	_show_needs()
	for item in _rows:
		if item == Things.HAMMER:
			var has_one: bool = Session.state.people[Session.me].get("has_hammer", false)
			_rows[item].has.text = "You have one" if has_one else ""
			_rows[item].button.visible = not has_one
		else:
			_rows[item].has.text = "%d here" % _has(item)
