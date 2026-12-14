class_name CraftPanel
extends ChunkyPanel

# What E opens: me, with what I'm wearing and what's in my tool hand, and what I can make. That's by hand, and at the workbench if
# I'm beside one. Each has how many are still to come, and it's all made while I do something else.

signal closed
signal tool_pressed

const ME := Vector2(176.0, 330.0)
const FIRST_TURN := 0.35

const WIDTH := 450.0
const PLANS_SHOWN := 2
# Counting what's in storage takes too long for every frame.
const LOOKS_EVERY := 0.25
const ABOUT := "Uses what you're carrying, then storage nearby. " + Clicks.HINT + "."
const NO_BENCH := "Stand by a workbench to make planks and bricks."

var _folks: Folks
var _hands: Hands
# The workbench I'm beside, or 0.
var _bench := 0
var _rows := {}
var _bench_part: VBoxContainer
var _no_bench := Chunky.label(NO_BENCH, Brush.WORDS - 1, Chunky.FAINT)
# What's made and has nowhere to go.
var _ready_words := Chunky.label("")
var _ready_row: Control
# What the plans still take.
var _needs := Chunky.stack([], 6)
var _last_needs := []
var _until_look := 0.0
var _me := Portrait.new(Portrait.WHOLE, ME, FIRST_TURN)
var _in_hand := ""


func _init(folks: Folks, hands: Hands) -> void:
	_folks = folks
	_hands = hands
	var title := Chunky.label("Crafting", Chunky.TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "E"}], func(): closed.emit())
	var by_hand := Chunky.stack([Chunky.label("By hand")], 6)
	_bench_part = Chunky.stack([Chunky.label("At the workbench")], 6)
	for item in Things.RECIPES:
		(by_hand if Making.is_by_hand(item) else _bench_part).add_child(_row(item))
	_ready_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ready_words.can_trim = true
	_ready_row = Chunky.row([_ready_words, ChunkyButton.new([{"words": "Take"}], func(): Session.ask("collect", {"id": _bench}), true)], 10)
	for part in [_ready_row, _needs]:
		_bench_part.add_child(part)
	var crafts := Chunky.stack([Chunky.row([title, close]), Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), by_hand, _no_bench, _bench_part])
	super([Chunky.row([_myself(), crafts], 20)])
	refresh()


# Nothing here can be swapped yet. These are where clothes and tools of the trade will go.
func _myself() -> Control:
	var look: Dictionary = Session.state.people[Session.me].look
	_me.can_turn = true
	_me.mouse_filter = Control.MOUSE_FILTER_STOP
	_me.tooltip_text = "Drag to turn around"
	_me.wear(look)
	var worn := []
	for one in [["Hat", "head", "hat"], ["Shirt", "top", "top"], ["Pants", "pants", "pants"], ["Boots", "boots", ""]]:
		var is_empty: bool = look.get(one[2], "") == "none"
		var shot := LookShot.new(one[1])
		add_child(shot, false, Node.INTERNAL_MODE_FRONT)
		shot.show_look(look)
		worn.append(WearSlot.new(one[0], null if is_empty else shot.get_texture(), "Work boots" if one[2] == "" else Creator.NAMES[one[2]][look[one[2]]]))
	var tool := WearSlot.new("Tool hand", Icons.texture(Things.HAMMER), "Hammer. B builds with it", "B")
	tool.pressed.connect(func(): tool_pressed.emit())
	var out := Chunky.row([Chunky.stack(worn, 6), _me, Chunky.stack([tool], 6)], 4)
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return out


func _row(item: String) -> Control:
	var recipe: Dictionary = Things.RECIPES[item]
	var out := {
		"has": Chunky.label("", Brush.WORDS - 1, Chunky.FAINT), "bar": WorkBar.new(),
		"stop": ChunkyButton.new([{"words": "Stop"}], func(): Session.ask("stop_making", {"id": _at(item), "item": item})),
		"button": ChunkyButton.new([{"words": "Make"}], func(): Session.ask("make", {"id": _at(item), "item": item, "many": Clicks.at_press()})),
	}
	out.button.tooltip_text = Clicks.HINT
	out.stop.tooltip_text = "You get back what isn't made yet"
	var goods: Array = recipe.takes.keys().map(func(one): return Things.some(one, recipe.takes[one]))
	var makes := Things.some(item, recipe.gives)
	var words := Chunky.stack([Chunky.label(Things.ITEMS[item].name), Chunky.label("%s %s %s" % [" and ".join(goods), "makes" if recipe.takes.values() == [1] else "make", makes], Brush.WORDS - 1, Chunky.FAINT)], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var icon := ChunkyLine.new([{"icon": item}])
	for part in [icon, out.has, out.stop, out.button]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rows[item] = out
	var row := Chunky.row([icon, words, out.has, out.stop, out.button], 10)
	row.custom_minimum_size.x = WIDTH
	return Chunky.stack([row, out.bar], 2)


# Where this is made: the workbench, or 0 for by hand.
func _at(item: String) -> int:
	return 0 if Making.is_by_hand(item) else _bench


func _who(item: String) -> Variant:
	return Session.me if Making.is_by_hand(item) else _bench


func _process(delta: float) -> void:
	var holds := _folks.held if Person._is_tool(_folks.held) else ""
	if holds != _in_hand:
		_in_hand = holds
		_me.figure.carry(holds)
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		refresh()
	for item in _rows:
		var work: Dictionary = Session.state.work.get(_who(item), {})
		_rows[item].bar.share = Making.share(work) if not work.is_empty() and not work.jobs.is_empty() and work.jobs[0].item == item else 0.0


# What I can make it out of here, which is what the host uses too.
func _has(item: String, is_at_bench: bool) -> int:
	return Homestead.has_of(Session.state, Session.me, Plot.middle(Plot.area(Session.state.builds[_bench])) if is_at_bench else _folks.spot, item)


func refresh() -> void:
	if not Session.is_in():
		return
	_bench = _hands.bench_beside()
	_no_bench.visible = _bench == 0
	_bench_part.visible = _bench != 0
	for item in _rows:
		var is_at_bench := not Making.is_by_hand(item)
		if is_at_bench and _bench == 0:
			continue
		var job := Making.job_for(Session.state, _who(item), item)
		_rows[item].has.text = "%d here" % _has(item, is_at_bench) if job.is_empty() else "%d to come" % (job.many * Things.RECIPES[item].gives)
		_rows[item].stop.visible = not job.is_empty()
	if _bench != 0:
		_show_needs()
		var ready: Dictionary = Session.state.work.get(_bench, {}).get("ready", {})
		_ready_row.visible = not ready.is_empty()
		_ready_words.text = "Made, but there's no storage near: %s" % " and ".join(ready.keys().map(func(item): return Things.some(item, ready[item])))


# The biggest buildings that aren't finished, each with a button for what's missing.
func _show_needs() -> void:
	var plans := Carpentry.still_needed(Session.state).slice(0, PLANS_SHOWN)
	var has := {}
	for item in _rows:
		# What's on its way counts too, or it would be made twice.
		var job := Making.job_for(Session.state, _who(item), item)
		has[item] = _has(item, true) + (0 if job.is_empty() else job.many * Things.RECIPES[item].gives) + Session.state.work.get(_who(item), {}).get("ready", {}).get(item, 0)
	if _last_needs == [plans, has]:
		return
	_last_needs = [plans, has.duplicate()]
	for row in _needs.get_children():
		_needs.remove_child(row)
		row.queue_free()
	for plan in plans:
		var goods: Array = plan.needs.keys().map(func(item): return Things.some(item, plan.needs[item]))
		var lots := {}
		var uses := []
		for item in plan.needs:
			var short: int = plan.needs[item] - has.get(item, 0)
			# The next plan can't count on the same ones.
			has[item] = maxi(-short, 0)
			if short > 0:
				lots[item] = ceili(float(short) / Things.RECIPES[item].gives)
				for from in Things.RECIPES[item].takes:
					uses.append(Things.some(from, Things.RECIPES[item].takes[from] * lots[item]))
		var words := Chunky.stack([
			Chunky.label("%s's plan, %d by %d" % [Things.names(plan.drew), plan.size.x, plan.size.y]),
			Chunky.label("Still needs %s. %s" % [" and ".join(goods), "Enough made or on the way" if lots.is_empty() else "Uses %s" % " and ".join(uses)], Brush.WORDS - 1, Chunky.FAINT)], 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Three long names would push the button off the end.
		for label in words.get_children():
			label.can_trim = true
		var button := ChunkyButton.new([{"words": "Make it all"}], func():
			for item in lots:
				Session.ask("make", {"id": _bench, "item": item, "many": mini(lots[item], Making.MOST_AT_ONCE)}))
		button.visible = not lots.is_empty()
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_needs.add_child(Chunky.row([words, button], 10))
