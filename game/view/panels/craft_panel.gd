class_name CraftPanel
extends ChunkyPanel

# What E opens: me, with what I'm wearing and what's in my tool hand, and what I can make. That's by hand, and at the workbench if
# I'm beside one. Beside those is the queue for each, and it's all made while I do something else.

signal closed
signal tool_pressed

const ME := Vector2(128.0, 330.0)
const FIRST_TURN := 0.35

const WIDTH := 298.0
# Beside the button.
const PLAN_WORDS := 170.0
const PLANS_SHOWN := 2
const MOST_SHOWN := 999
# Counting what's in storage takes too long for every frame.
const LOOKS_EVERY := 0.25
const ABOUT := "Uses what you're carrying, then storage in the same building and its stockpiles, or nearby if you're outside. " + Clicks.HINT + "."
const SMILES := 1.6
const NO_BENCH := "Stand by a workbench to make planks and bricks."

var _folks: Folks
var _hands: Hands
# The workbench I'm beside, or 0.
var _bench := 0
var _rows := {}
var _bench_part: VBoxContainer
var _no_bench := Chunky.label(NO_BENCH, Brush.WORDS - 1, Chunky.FAINT)
var _my_queue := QueueList.new("In your hands")
var _bench_queue := QueueList.new("At the workbench")
# What the plans still take.
var _needs := Chunky.stack([], 6)
var _last_needs := []
var _until_look := 0.0
var _me := Portrait.new(Portrait.WHOLE, ME, FIRST_TURN)
var _in_hand := ""
# Pleased with what I just picked, for this much longer.
var _smiles := 0.0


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
	_my_queue.is_by_hand = true
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	var crafts := Chunky.stack([title, Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), by_hand, _no_bench, _bench_part])
	var queues := Chunky.stack([close, _my_queue, _bench_queue], 14)
	super([Chunky.row([Chunky.stack([_myself(), _needs], 12), crafts, queues], 8)])
	refresh()


# Nothing here can be swapped yet. These are where clothes and tools of the trade will go.
func _myself() -> Control:
	var look: Dictionary = Session.state.people[Session.me].look
	_me.can_turn = true
	# Their elbows go behind the boxes beside them.
	_me.show_behind_parent = true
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
	var tool := WearSlot.new("Hammer", Icons.texture(Things.HAMMER), "Take out your hammer. B does it too", "B")
	tool.pressed.connect(func(): tool_pressed.emit())
	var out := Chunky.row([Chunky.stack(worn, 6), _me, Chunky.stack([tool], 6)], 0)
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return out


func _row(item: String) -> Control:
	var recipe: Dictionary = Things.RECIPES[item]
	var out := {
		"has": Chunky.label("", Brush.WORDS - 1, Chunky.FAINT),
		"button": ChunkyButton.new([{"words": "Make"}], func():
			_smiles = SMILES
			Session.ask("make", {"id": _at(item), "item": item, "many": Clicks.at_press()})),
	}
	out.button.tooltip_text = Clicks.HINT
	# As wide as it gets, so the button never slides out from under the mouse.
	out.has.at_least = Brush.words_size("%d+ here" % MOST_SHOWN, -1.0, Brush.WORDS - 1).x
	var goods: Array = recipe.takes.keys().map(func(one): return Things.some(one, recipe.takes[one]))
	var makes := Things.some(item, recipe.gives)
	var words := Chunky.stack([Chunky.label(Things.ITEMS[item].name), Chunky.label("%s %s %s" % [" and ".join(goods), "makes" if recipe.takes.values() == [1] else "make", makes], Brush.WORDS - 1, Chunky.FAINT)], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var icon := ChunkyLine.new([{"icon": item}])
	for part in [icon, out.has, out.button]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rows[item] = out
	var row := Chunky.row([icon, words, out.has, out.button], 6)
	row.custom_minimum_size.x = WIDTH
	return row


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
	_smiles -= delta
	_me.figure.pull("happy" if _smiles > 0.0 else "thinking")
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		refresh()


# What I can make it out of here, which is what the host uses too.
func _has(item: String, is_at_bench: bool) -> int:
	return Homestead.has_of(Session.state, Session.me, Plot.middle(Plot.area(Session.state.builds[_bench])) if is_at_bench else _folks.spot, item, is_at_bench)


func refresh() -> void:
	if not Session.is_in():
		return
	_bench = _hands.bench_beside()
	_no_bench.visible = _bench == 0
	_bench_part.visible = _bench != 0
	_bench_queue.visible = _bench != 0
	_needs.visible = _bench != 0
	_bench_queue.bench = _bench
	for queue in [_my_queue, _bench_queue]:
		queue.refresh()
	for item in _rows:
		var is_at_bench := not Making.is_by_hand(item)
		if is_at_bench and _bench == 0:
			continue
		var has := _has(item, is_at_bench)
		_rows[item].has.text = "%d here" % has if has <= MOST_SHOWN else "%d+ here" % MOST_SHOWN
	if _bench != 0:
		_show_needs()


# The biggest buildings that aren't finished, each with a button for what's missing.
func _show_needs() -> void:
	var plans := Carpentry.still_needed(Session.state).slice(0, PLANS_SHOWN)
	var has := {}
	for item in _rows:
		# What's on its way counts too, or it would be made twice.
		has[item] = _has(item, true) + Making.coming(Session.state, _who(item), item) + Session.state.work.get(_who(item), {}).get("ready", {}).get(item, 0)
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
			Chunky.paragraph("%s's plan, %d by %d" % [Things.names(plan.drew), plan.size.x, plan.size.y], PLAN_WORDS),
			Chunky.paragraph("Still needs %s. %s" % [" and ".join(goods), "Enough made or on the way" if lots.is_empty() else "Uses %s" % " and ".join(uses)], PLAN_WORDS, Brush.WORDS - 1, Chunky.FAINT)], 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := ChunkyButton.new([{"words": "Make it all"}], func():
			for item in lots:
				Session.ask("make", {"id": _bench, "item": item, "many": mini(lots[item], Making.MOST_AT_ONCE)}))
		button.visible = not lots.is_empty()
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_needs.add_child(Chunky.row([words, button], 10))
