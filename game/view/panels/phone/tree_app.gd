class_name TreeApp
extends VBoxContainer

# Research on the phone, the stop's tree (Unlocks): the branches, and beside them the picked node with its buttons for
# chipping points in and taking them back, or everyone's points and the next deeds that pay. The phone turns sideways for
# it. It works the same for everyone: each button asks the host, who knows whose points they are.

const TITLE := "Research"
const HOW := "Deeds pay every player points. Click something to see it and chip yours in. Once it's full, what's in it opens for the whole stop."
const ALL_OPEN := "Everything's open on this land, so there's nothing to research."
const YOURS := "You've got %d point%s"
const SECRET := "You'll see what's in it once you can chip in."
const NEEDS_FIRST := "needs %s first"
# For one that waits till somebody's been out to the mine, in a tip and in what it needs.
const MINE_TRIP := "a trip to the old mine"
const HEAR_WAL := "Take a cab to the old mine and hear Wal out"
const COMES_LATER := "Still to come, in chapter %d."
const NOTHING := "Nothing to build."
const NEW_CHAPTER := "Opening it starts the next chapter."
const NEEDS_TOO := "%s (needs %s too)"
const GUIDE_FREE := "The first-days guide opens this free."
const CREW_WHY := "That counts who's played today and who shares points, or the usual crew over %d days if it's more." % Unlocks.CREW_DAYS
const CAFE_ENDS := "Open %s to finish it. Click it on the left to see how."
const ANY_OF := "Any %d of these"
const AND_ANY_OF := "And any %d of these"
const IN := "%d of %d in"
const MINE := "%d of them yours"
const FROM_SHARED := "%d from crew who share"
const NONE_TO_SPEND := "You've got no points to spend. Deeds pay more."
const NONE_TO_TAKE := "None of yours to take back."
const TAKE_BACK := "Take back"
const NONE_IN := "Take back (none of yours in it)"
const SHARES := "Let the crew spend my points"
const DUE := "Done, pays at dawn"
const PAYS := "%s, pays %d point%s"
const AT_THE_TOP := "Every deed done"
# The two sides of the panel.
const NODE := "node"
const POINTS := "points"
const DAYS := "Days"
# What can change what's shown.
const HEARS := ["deeds", "tiers", "chip", "unlock", "share", "player", "seen", "crew_days", "build", "piece", "roof", "unroof", "person", "renamed", "tutorial", "morning"]
# What changes what stands, for the deeds counted from it.
const STANDS := ["build", "piece", "roof", "unroof"]
const WORDS := Brush.WORDS - 1
const WIDE := ParkingApp.WIDE
const INNER := ParkingApp.INNER
const GOOD := Color("9be07a")

var map := TreeMap.new()
var panel: ChunkyPanel
var node_tab: ChunkyButton
var points_tab: ChunkyButton
var tab := POINTS
# {"chip 1": its button} for what's showing: chip or unchip and how many, and "share".
var buttons := {}
var _yours := Chunky.label("", Brush.WORDS, GOOD)
var _none := PhonePanel.words(ALL_OPEN, Brush.WORDS, Brush.LIGHT)
var _body: HBoxContainer
var _below := Chunky.stack([], 8)
var _scroll := ChunkyScroll.new(_below)
var _is_stale := true
# What stands (Unlocks.standing), counted again only when the Points tab needs it: nothing on Node goes by it.
var _stand := {}
var _stand_is_old := true
var _were_here := []
# What the panel's showing, as _node_parts and _points_parts say it, so it's only made again when that changes.
var _shown := []
# The node to pick once the phone's up, as it says where to go before it is.
var _waits_for := ""


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(Chunky.row([PhonePanel.head(TITLE), _yours], 10))
	add_child(_none)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := ChunkyScroll.new(map)
	left.at_most = 0.0
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# As tall as there's room for, and it scrolls only when that's too little.
	map.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	node_tab = ChunkyButton.new([{"words": "Picked"}], show_tab.bind(NODE))
	points_tab = ChunkyButton.new([{"words": "Points"}], show_tab.bind(POINTS))
	for button: ChunkyButton in [node_tab, points_tab]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.at_most = 0.0
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel = ChunkyPanel.new([Chunky.row([node_tab, points_tab], 6), _scroll], ParkingApp.PAD, 8)
	panel.line = PhonePanel.EDGE
	panel.custom_minimum_size.x = WIDE
	_body = Chunky.row([left, panel], 10)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_body)
	map.picked.connect(pick)


func _ready() -> void:
	Session.changed.connect(func(change: Dictionary):
		# A person changes with every pocketful. Only who's here matters.
		if change.do in HEARS and (change.do != "person" or Session.people_here() != _were_here) or change.do == "mine" and change.field == "heard":
			_is_stale = true
		if change.do in STANDS:
			_stand_is_old = true)
	# Pictures and ticks are sized for the window.
	get_window().size_changed.connect(func():
		_shown = []
		_is_stale = true)
	refresh()


# The picked node, for the phone to come back to, or "" on Points.
func where() -> Variant:
	return map.picked_node if tab == NODE else ""


func go_to(page: Variant) -> void:
	if page is String and page != "":
		_waits_for = page
		_is_stale = true
		refresh()


# Shows a node, if there is one.
func pick(node: String) -> void:
	if map.nodes.has(node):
		map.picked_node = node
		show_tab(NODE)


func show_tab(which: String) -> void:
	if tab != which:
		_scroll.scroll_vertical = 0
	tab = which
	_is_stale = true
	refresh()


# Looks every frame, but only works anything out when something's changed, and not while a button's held down, which
# making it again would lose.
func refresh() -> void:
	if not _is_stale or not Session.is_in() or not is_inside_tree() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _shown.is_empty() and _is_pointed_at():
		return
	_is_stale = false
	var state := Session.state
	var is_on := Unlocks.is_on(state)
	_none.visible = not is_on
	_body.visible = is_on
	_yours.visible = is_on
	if not is_on:
		return
	_were_here = Session.people_here()
	if _stand_is_old and tab == POINTS:
		_stand_is_old = false
		_stand = Unlocks.standing(state)
	var stand := _stand
	var me := Unlocks.player_of(state, Session.me)
	map.nodes = shown_nodes(state, stand)
	if map.nodes.has(_waits_for):
		map.picked_node = _waits_for
		tab = NODE
	_waits_for = ""
	var mine := balance_of(state, me)
	_yours.text = YOURS % [mine, "" if mine == 1 else "s"]
	node_tab.is_main = tab == NODE
	points_tab.is_main = tab == POINTS
	var parts := node_parts(state, map.picked_node, me, stand) if tab == NODE else points_parts(state, Session.me, stand)
	if parts != _shown:
		_shown = parts
		_fill(parts)


func _is_pointed_at() -> bool:
	return buttons.values().any(func(button): return button.is_hovered())


static func balance_of(state: Dictionary, player: String) -> int:
	return maxi(Unlocks.balance(state, player), 0) if player != "" else 0


# What the map shows of each node. One that can't be bought yet only says roughly what it's about, never what's in it, and
# later chapters' are blacked out (is_far).
static func shown_nodes(state: Dictionary, stand: Dictionary) -> Dictionary:
	var out := {}
	for node: String in Unlocks.NODES:
		var is_open: bool = state.nodes.has(node)
		var is_next := not is_open and Unlocks.why_not(state, node, stand) == ""
		var inside := Unlocks.things_in(node) if is_open or is_next else []
		var price := Unlocks.cost(state, node)
		var many := Unlocks.chipped_in(state, node)
		var told := Things.names(inside.map(func(what): return Unlocks.thing_name(what))) if not inside.is_empty() else TreeMap.UNKNOWN
		var is_far := is_to_come(state, node)
		if is_far:
			told = COMES_LATER % Unlocks.NODES[node].chapter
		elif Unlocks.NODES[node].has("capstone"):
			told = NEW_CHAPTER
		elif not is_open and not is_next:
			var before: Array = Unlocks.NODES[node].after.filter(func(one): return not state.nodes.has(one)).map(func(one): return Unlocks.node_name(one))
			if Unlocks.waits_for_mine(state, node):
				before.append(MINE_TRIP)
			told = NEEDS_FIRST % " and ".join(before) if not before.is_empty() else TreeMap.UNKNOWN
		out[node] = {"at": Unlocks.OPEN if is_open else Unlocks.NEXT if is_next else Unlocks.LATER, "is_far": is_far, "in": many, "cost": price,
			"shows": inside[0] if not inside.is_empty() else "", "tip": "%s: %s%s" % [Unlocks.node_name(node), told, "\n" + IN % [many, price] if is_next else ""]}
	return out


# Whether it's in a later chapter than the stop's in, and not open anyway.
static func is_to_come(state: Dictionary, node: String) -> bool:
	return Unlocks.NODES[node].chapter > int(state.get("chapter", 1)) and not state.nodes.has(node)


# What the panel says, as plain parts (see _fill).
static func node_parts(state: Dictionary, node: String, me: String, stand: Dictionary) -> Array:
	if node == "" or not Unlocks.NODES.has(node):
		return [["words", HOW, Brush.LIGHT]]
	var it: Dictionary = Unlocks.NODES[node]
	var why := Unlocks.why_not(state, node, stand)
	var is_open: bool = state.nodes.has(node)
	var out := [["title", Unlocks.node_name(node), "Open" if is_open else ""]]
	if is_to_come(state, node):
		out.append(["words", COMES_LATER % it.chapter, Brush.LIGHT])
	elif it.has("capstone"):
		out.append(["words", NEW_CHAPTER, Brush.LIGHT])
	elif Unlocks.is_secret(state, node, stand):
		out.append(["words", SECRET, Chunky.FAINT])
	else:
		var inside := Unlocks.things_in(node)
		for what: String in inside:
			var too := Unlocks.needs_too(state, what, node)
			var name := Unlocks.thing_name(what)
			out.append(["thing", what, name if too.is_empty() else NEEDS_TOO % [name, Things.names(too.map(func(one): return Unlocks.node_name(one)))]])
		if inside.is_empty():
			out.append(["words", NOTHING, Chunky.FAINT])
		elif not is_open and Tutorial.is_on(state) and inside.all(func(what): return Unlocks.THINGS[what].has("guide")):
			out.append(["words", GUIDE_FREE, GOOD])
	if is_open:
		return out
	# What it needs goes last once that's all there, so the buttons are near the top.
	var needs := []
	if not it.after.is_empty():
		needs.append(["words", "Needs", Chunky.FAINT])
		for before: String in it.after:
			needs.append(["check", Unlocks.node_name(before), state.nodes.has(before), ""])
	if it.get("after_mine", false):
		needs.append(["check", HEAR_WAL, not Unlocks.waits_for_mine(state, node), ""])
	if why != "":
		out.append_array(needs)
	if is_to_come(state, node):
		return out
	if it.has("capstone") and why != "":
		var cap: Dictionary = Unlocks.CHAPTERS[it.capstone - 1]
		for deed: Array in Unlocks.scaled(state, cap.needs):
			out.append(_deed_check(state, deed, stand))
		if not cap.of.is_empty():
			out.append(["words", AND_ANY_OF % cap.some, Chunky.FAINT])
			for deed: Array in Unlocks.scaled(state, cap.of):
				out.append(_deed_check(state, deed, stand))
	var price := Unlocks.cost(state, node)
	var many := Unlocks.chipped_in(state, node)
	out.append(["words", Unlocks.cost_words(state, node), Brush.LIGHT])
	var mine := Unlocks.own_in(state, me, node)
	out.append(["bar", many, price])
	out.append(["words", IN % [many, price] + (". " + MINE % mine if mine > 0 else "") + ".", Brush.LIGHT])
	if why == "":
		var purse := Unlocks.purse(state, me)
		var left := maxi(price - many, 0)
		var chips := []
		for some: int in [1, 5]:
			chips.append([str(some), some, "" if some <= mini(purse, left) else "Only %d more fit%s." % [left, "s" if left == 1 else ""] if some <= purse else "You've only got %d to spend." % purse])
		# As much as I can, if that isn't enough to fill it.
		var is_enough := purse >= left
		chips.append(["Fill it" if is_enough or purse == 0 else "All %d" % purse, left if is_enough else purse, "" if purse > 0 and left > 0 else NONE_TO_SPEND])
		out.append(["buttons", "Chip in", "chip", node, chips])
		var shared := purse - balance_of(state, me)
		if purse == 0:
			out.append(["words", NONE_TO_SPEND, Chunky.FAINT])
		elif shared > 0:
			out.append(["words", "You've got %d, and %s." % [purse - shared, FROM_SHARED % shared], Chunky.FAINT])
	# Points can come back out even if what the node needs has changed since.
	if why == "" or mine > 0:
		var takes := []
		for some: int in [1, 5]:
			takes.append([str(some), some, "" if some <= mine else NONE_TO_TAKE if mine == 0 else "Only %d to take back." % mine])
		takes.append(["All", mine, "" if mine > 0 else NONE_TO_TAKE])
		out.append(["buttons", TAKE_BACK if mine > 0 else NONE_IN, "unchip", node, takes])
	if why == "":
		out.append_array(needs)
	if Unlocks.cost_crew(state) > 1:
		out.append(["words", CREW_WHY, Chunky.FAINT])
	return out


static func _deed_check(state: Dictionary, deed: Array, stand: Dictionary) -> Array:
	if deed[0] == "":
		return ["check", TreeMap.UNKNOWN, false, ""]
	return ["check", Unlocks.asks(state, deed), Unlocks.is_done(state, [deed], stand), Unlocks.progress(state, deed, stand) if deed[1] > 1 else ""]


# What finishes the chapter. One a capstone ends points to it, as its own page has the rest.
static func _goal_parts(state: Dictionary, stand: Dictionary) -> Array:
	var goals := Unlocks.goals(state, stand)
	if goals.node != "":
		var name := Unlocks.node_name(goals.node)
		return [["words", CAFE_ENDS % (name.left(1).to_lower() + name.substr(1)), Brush.LIGHT]]
	if goals.needs.is_empty() and goals.of.is_empty():
		return []
	var out: Array = [["words", "To finish it", Chunky.FAINT]] + goals.needs.map(func(deed): return _deed_check(state, deed, stand))
	if not goals.of.is_empty():
		out.append(["words", (ANY_OF if goals.needs.is_empty() else AND_ANY_OF) % goals.some, Chunky.FAINT])
		out.append_array(goals.of.map(func(deed): return _deed_check(state, deed, stand)))
	return out


# Everyone's points, whether the crew can spend mine, and the deed nearest paying for each kind of business.
static func points_parts(state: Dictionary, my_name: String, stand: Dictionary) -> Array:
	var me := Unlocks.player_of(state, my_name)
	var out := [["title", Unlocks.chapter_name(int(state.get("chapter", 1))), ""]]
	out.append_array(_goal_parts(state, stand))
	out.append(["title", "To spend", ""])
	for one: Dictionary in crew_of(state, my_name):
		out.append(["player", one.name, one.points, one.is_here, one.shares])
	out.append(["share", state.share.has(me)])
	out.append(["title", "Next deeds", ""])
	for branch: String in Unlocks.BRANCHES + [DAYS]:
		# Nobody can get anything from scrap until Metal's first is within reach, so its deeds aren't offered before.
		if branch == "metal" and Unlocks.is_secret(state, "metal_1", stand):
			continue
		var next := Unlocks.next_deed(state, branch.capitalize(), stand)
		var color: Color = TreeMap.COLORS.get(branch, Brush.LIGHT)
		if next.is_empty():
			out.append(["deed", branch.capitalize(), color, AT_THE_TOP, ""])
		else:
			out.append(["deed", branch.capitalize(), color, Unlocks.asks(state, next.deed), DUE if next.is_due else PAYS % [Unlocks.progress(state, next.deed, stand), next.pays, "" if next.pays == 1 else "s"]])
	return out


# The next deed for each kind of business that's still to do, nearest paying first: [{"deed": [key, how many], "tier", "pays",
# "words"}]. For DeedsCard.
static func nearest(state: Dictionary, stand: Dictionary) -> Array:
	var out := []
	for branch: String in Unlocks.BRANCHES + [DAYS]:
		if branch == "metal" and Unlocks.is_secret(state, "metal_1", stand):
			continue
		var next := Unlocks.next_deed(state, branch.capitalize(), stand)
		if next.is_empty() or next.is_due:
			continue
		out.append({"deed": next.deed, "tier": int(state.get("tiers", {}).get(next.deed[0], 0)), "pays": next.pays, "words": Unlocks.asks(state, next.deed),
			"share": Unlocks.value(state, next.deed[0], stand) / float(next.deed[1])})
	out.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return one.share > other.share)
	return out


# Each player once, me first, then who's here, then the rest: {name, points, is_here, shares}. One with several characters
# goes by the one who's here, or their first.
static func crew_of(state: Dictionary, my_name: String) -> Array:
	var by_player := {}
	for name: String in state.people:
		var person: Dictionary = state.people[name]
		var player := Unlocks.player_of(state, name)
		if player == "" or not state.spent.has(player):
			continue
		var is_here: bool = person.get("here", false)
		if not by_player.has(player) or name == my_name or is_here and not by_player[player].is_here and by_player[player].rank > 0:
			by_player[player] = {"name": "You" if name == my_name else name, "points": balance_of(state, player), "is_here": is_here,
				"shares": state.share.has(player), "rank": 0 if name == my_name else 1 if is_here else 2}
	var out := by_player.values()
	out.sort_custom(func(one, other): return one.rank < other.rank or one.rank == other.rank and one.name.naturalnocasecmp_to(other.name) < 0)
	return out


func _fill(parts: Array) -> void:
	buttons = {}
	for part in _below.get_children():
		_below.remove_child(part)
		part.queue_free()
	for part: Array in parts:
		_below.add_child(_made(part))


func _made(part: Array) -> Control:
	match part[0]:
		"title":
			var title := PhonePanel.words(part[1], Chunky.TITLE, Brush.LIGHT, INNER if part[2] == "" else INNER - 60.0)
			return Chunky.row([title, Chunky.label(part[2], WORDS, GOOD)], 6) if part[2] != "" else title
		"thing":
			return _thing(part[1], part[2])
		"check":
			return _check(part[1], part[2], part[3])
		"bar":
			return Bar.new(part[1], part[2])
		"buttons":
			return _amounts(part[1], part[2], part[3], part[4])
		"player":
			return _player(part[1], part[2], part[3], part[4])
		"share":
			return _share(part[1])
		"deed":
			var lines := Chunky.stack([PhonePanel.words("%s: %s" % [part[1], part[3]], WORDS, part[2], INNER)], 2)
			if part[4] != "":
				lines.add_child(PhonePanel.words(part[4], WORDS, Chunky.FAINT, INNER))
			return lines
	return PhonePanel.words(part[1], WORDS, part[2], INNER)


func _thing(what: String, words: String) -> Control:
	if not is_instance_valid(TreeMap.shots):
		return PhonePanel.words(words, WORDS, Brush.LIGHT, INNER)
	var shot := TextureRect.new()
	shot.texture = BuildShot.of(what, TreeMap.shots)
	shot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.custom_minimum_size = Vector2(BuildShot.CELLS) * maxf(BuildTray.Tile.each_of(self) - 1.0 / Brush.screen_scale(), 1.0 / Brush.screen_scale())
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name := PhonePanel.words(words, WORDS, Brush.LIGHT, INNER - shot.custom_minimum_size.x - 6.0)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.row([shot, name], 6)


# Something needed, bright with a tick once it's there, and where it's up to.
func _check(words: String, is_met: bool, progress: String) -> Control:
	var tick := Tick.new(is_met, Brush.new(self).each)
	var said := words if progress == "" or is_met else "%s (%s)" % [words, progress]
	return Chunky.row([tick, PhonePanel.words(said, WORDS, GOOD if is_met else Brush.LIGHT, INNER - tick.custom_minimum_size.x - 6.0)], 6)


# A row of amounts, each asking the host for that many: [words, how many, why not or ""].
func _amounts(words: String, does: String, node: String, amounts: Array) -> Control:
	var row := Chunky.row([], 6)
	for one: Array in amounts:
		var many: int = one[1]
		var button := ChunkyButton.new([{"words": one[0], "size": WORDS}], func(): Session.ask(does, {"node": node, "many": many}), does == "chip" and one[2] == "")
		button.disabled = one[2] != ""
		button.tooltip_text = one[2]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons["%s %s" % [does, one[0]]] = button
		row.add_child(button)
	return Chunky.stack([Chunky.label(words, WORDS, Chunky.FAINT), row], 4)


func _player(name: String, points: int, is_here: bool, shares: bool) -> Control:
	var label := Chunky.label(name + (" (shares)" if shares else ""), WORDS, Brush.LIGHT if is_here else Chunky.FAINT)
	label.can_trim = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Chunky.row([label, Chunky.label(str(points), WORDS, GOOD if is_here else Chunky.FAINT)], 6)


func _share(is_on: bool) -> Control:
	var button := ChunkyButton.new([{"words": "On" if is_on else "Off", "size": WORDS}], func(): Session.ask("share", {"on": not is_on}), is_on)
	button.tooltip_text = "Whoever's playing can chip your points in, while you're here or away"
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buttons["share"] = button
	return Chunky.row([button, PhonePanel.words(SHARES, WORDS, Brush.LIGHT, INNER - 70.0)], 8)


# How full a node is.
class Bar extends Control:
	const HIGH := 12.0
	var _share := 0.0
	var _fill: Color

	func _init(many: int, price: int, fill := PlainLook.HIGHLIGHT) -> void:
		_fill = fill
		_share = clampf(many / maxf(price, 1.0), 0.0, 1.0)
		custom_minimum_size = Vector2(0.0, HIGH)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		custom_minimum_size.y = maxf(HIGH, Brush.new(self).each * 5.0)

	func _draw() -> void:
		var brush := Brush.new(self)
		brush.box(Rect2(Vector2.ZERO, size), PlainLook.FIELD, PlainLook.FAINT.darkened(0.3), true)
		var inside := Rect2(Vector2.ZERO, size).grow(-brush.each)
		draw_rect(Rect2(inside.position, Vector2(roundf(inside.size.x * _share), inside.size.y)), _fill)


# A tick for what's there, or an empty box.
class Tick extends Control:
	var _is_met := false

	func _init(is_met: bool, each: float) -> void:
		_is_met = is_met
		custom_minimum_size = Vector2(TreeMap.TICK[0].length(), 7.0) * each
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var each := Brush.new(self).each
		if not _is_met:
			Brush.new(self).box(Rect2(Vector2.ZERO, Vector2.ONE * each * 7.0), PlainLook.FIELD, PlainLook.FAINT)
			return
		for y in TreeMap.TICK.size():
			for x in TreeMap.TICK[y].length():
				if TreeMap.TICK[y][x] == "#":
					draw_rect(Rect2(Brush.snapped_on(self, Vector2(x, y) * each), Vector2.ONE * each), GOOD)
