class_name TreeApp
extends VBoxContainer

# Research on the phone, the stop's tree (Unlocks), across the whole of it: anyone puts the stop's points in with the plus
# on a node and takes them back with the minus (TreeMap). Beside the one that's pointed at or picked is a card saying what's
# in it and what it needs, and Deeds opens a list of what pays next. The phone turns sideways for it.

const TITLE := "Research"
const HOW := "Everyone shares the stop's points. Press + on something to put some in, then Confirm. Once it's full, what's in it opens."
const ALL_OPEN := "Everything's open on this land, so there's nothing to research."
const HAS := "%d point%s to spend"
const SECRET := "You'll see what's in it once you can put points in."
# For one that waits till somebody's been out to the mine.
const HEAR_WAL := "Take a cab to the old mine and hear Wal out"
const COMES_LATER := "Still to come, in chapter %d."
const NOTHING := "Nothing to build."
const NEW_CHAPTER := "Opening it starts the next chapter."
const NEEDS_TOO := "%s (needs %s too)"
const GUIDE_FREE := "The first-days guide opens this free."
const CAFE_ENDS := "Open %s to finish it. Point at it to see how."
const ANY_OF := "Any %d of these"
const AND_ANY_OF := "And any %d of these"
const NONE_TO_SPEND := "There are no points to spend. Deeds pay more."
const DUE := "Done, pays at dawn"
const PAYS := "%s, pays %d point%s"
const AT_THE_TOP := "Every deed done"
const DAYS := "Days"
# What can change what's shown.
const HEARS := ["deeds", "tiers", "chip", "points", "unlock", "seen", "crew_days", "build", "piece", "roof", "unroof", "tutorial", "morning"]
# What changes what stands, for the deeds counted from it.
const STANDS := ["build", "piece", "roof", "unroof"]
const WORDS := Brush.WORDS - 1
const WIDE := ParkingApp.WIDE
const INNER := ParkingApp.INNER
const GOOD := Color("9be07a")

var map := TreeMap.new()
# What's in the node pointed at or picked, and the deeds that pay next.
var card: ChunkyPanel
var deeds: ChunkyPanel
var deeds_button: ChunkyButton
var _has := Chunky.label("", Brush.WORDS, GOOD)
var _none := PhonePanel.words(ALL_OPEN, Brush.WORDS, Brush.LIGHT)
var _body := Control.new()
var _on_card := Chunky.stack([], 8)
var _on_deeds := Chunky.stack([], 8)
var _is_stale := true
# What stands (Unlocks.standing), counted again only for the deeds or a capstone, as nothing else goes by it.
var _stand := {}
var _stand_is_old := true
# What each is showing, as node_parts and deeds_parts say it, so it's only made again when that changes, and which node.
var _card_shows := []
var _deeds_show := []
var _card_for := ""
# The node to pick once the phone's up, as it says where to go before it is.
var _waits_for := ""


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	deeds_button = ChunkyButton.new([{"words": "Deeds"}], func(): show_deeds(not deeds.visible))
	deeds_button.tooltip_text = "What pays the stop more points"
	_has.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(Chunky.row([PhonePanel.head(TITLE), _has, deeds_button], 12))
	add_child(_none)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tree := ChunkyScroll.new(map)
	# As tall as there's room for, and it scrolls only when that's too little.
	map.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	card = _over([_on_card])
	_let_through(card)
	var scroll := ChunkyScroll.new(_on_deeds)
	scroll.at_most = 0.0
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deeds = _over([scroll])
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for part: Control in [tree, card, deeds]:
		_body.add_child(part)
	tree.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deeds.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	deeds.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_body)
	map.picked.connect(pick)
	map.confirmed.connect(func(node: String, many: int): Session.ask("chip" if many > 0 else "unchip", {"node": node, "many": absi(many)}))


# A box that goes over the tree.
func _over(children: Array) -> ChunkyPanel:
	var out := ChunkyPanel.new(children, ParkingApp.PAD, 8)
	out.line = PhonePanel.EDGE
	out.solid = true
	out.custom_minimum_size.x = WIDE
	out.visible = false
	return out


func _ready() -> void:
	Session.changed.connect(func(change: Dictionary):
		if change.do in HEARS or change.do == "mine" and change.field == "heard":
			_is_stale = true
		if change.do in STANDS:
			_stand_is_old = true)
	Session.answered.connect(func(action: String, why: String):
		if action in ["chip", "unchip"] and why != "":
			map.refused())
	# Pictures and ticks are sized for the window.
	get_window().size_changed.connect(func():
		_card_shows = []
		_deeds_show = []
		_is_stale = true)
	refresh()


# The picked node, for the phone to come back to, or "".
func where() -> Variant:
	return map.picked_node


func go_to(page: Variant) -> void:
	if page is String and page != "":
		_waits_for = page
		show_deeds(false)


# Shows a node till another's pointed at, or none with "".
func pick(node: String) -> void:
	map.picked_node = node if map.nodes.has(node) else ""
	_is_stale = true
	refresh()


func show_deeds(is_up: bool) -> void:
	deeds.visible = is_up
	deeds_button.is_main = is_up
	_is_stale = true
	refresh()


# Looks every frame, but only works anything out when something's changed.
func refresh() -> void:
	if not Session.is_in() or not is_inside_tree():
		return
	var wanted := map.pointed if map.pointed != "" else map.picked_node if not deeds.visible else ""
	if _is_stale or wanted != _card_for:
		_work_out(wanted)
	if card.visible:
		_place_card()


func _work_out(wanted: String) -> void:
	_is_stale = false
	var state := Session.state
	var is_on := Unlocks.is_on(state)
	_none.visible = not is_on
	for part: Control in [_body, _has, deeds_button]:
		part.visible = is_on
	if not is_on:
		return
	var needs_stand: bool = deeds.visible or Unlocks.NODES.get(wanted, {}).has("capstone") or map.nodes.is_empty()
	if _stand_is_old and needs_stand:
		_stand_is_old = false
		_stand = Unlocks.standing(state)
	var points := Unlocks.balance(state)
	map.nodes = shown_nodes(state, _stand)
	map.to_spend = points
	_has.text = HAS % [points, "" if points == 1 else "s"]
	if map.nodes.has(_waits_for):
		map.picked_node = _waits_for
		wanted = _waits_for
	_waits_for = ""
	_card_for = wanted
	card.visible = wanted != ""
	if card.visible:
		_card_shows = _fill(_on_card, node_parts(state, wanted, _stand), _card_shows)
	if deeds.visible:
		_deeds_show = _fill(_on_deeds, deeds_parts(state, _stand), _deeds_show)


# Beside its node, on whichever side has room, or over it for a bar right across. Clicks go through it to what's under.
func _place_card() -> void:
	card.reset_size()
	var node := map.taken_by(_card_for)
	node.position += map.global_position - _body.global_position
	var gap := Brush.new(self).each * 2.0
	var at := Vector2(node.end.x + gap, node.position.y)
	if at.x + card.size.x > _body.size.x:
		at.x = node.position.x - gap - card.size.x
	if at.x < 0.0:
		at = Vector2(node.get_center().x - card.size.x / 2.0, node.position.y - gap - card.size.y)
	card.position = at.clamp(Vector2.ZERO, (_body.size - card.size).max(Vector2.ZERO)).round()


# What the map shows of each node. One that can't be bought yet only says roughly what it's about, never what's in it, and
# later chapters' are blacked out (is_far).
static func shown_nodes(state: Dictionary, stand: Dictionary) -> Dictionary:
	var out := {}
	for node: String in Unlocks.NODES:
		var is_open: bool = state.nodes.has(node)
		var is_next := not is_open and Unlocks.why_not(state, node, stand) == ""
		var inside := Unlocks.things_in(node) if is_open or is_next else []
		out[node] = {"at": Unlocks.OPEN if is_open else Unlocks.NEXT if is_next else Unlocks.LATER, "is_far": is_to_come(state, node), "in": Unlocks.chipped_in(state, node),
			"cost": Unlocks.cost(node), "shows": inside[0] if not inside.is_empty() else ""}
	return out


# Whether it's in a later chapter than the stop's in, and not open anyway.
static func is_to_come(state: Dictionary, node: String) -> bool:
	return Unlocks.NODES[node].chapter > int(state.get("chapter", 1)) and not state.nodes.has(node)


# What the card says, as plain parts (see _made).
static func node_parts(state: Dictionary, node: String, stand: Dictionary) -> Array:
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
	var many := Unlocks.chipped_in(state, node)
	out.append(["words", Unlocks.cost_words(node) + (", and %d in it." % many if many > 0 else "."), Brush.LIGHT])
	if why == "" and Unlocks.balance(state) == 0:
		out.append(["words", NONE_TO_SPEND, Chunky.FAINT])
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


# How it works, what finishes the chapter, and the deed nearest paying for each kind of business.
static func deeds_parts(state: Dictionary, stand: Dictionary) -> Array:
	var out := [["words", HOW, Brush.LIGHT], ["title", Unlocks.chapter_name(int(state.get("chapter", 1))), ""]]
	out.append_array(_goal_parts(state, stand))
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


# Puts these on a card, if they aren't what it had, and gives them back.
func _fill(on: Control, parts: Array, had: Array) -> Array:
	if parts != had:
		for part in on.get_children():
			on.remove_child(part)
			part.queue_free()
		for part: Array in parts:
			var made := _made(part)
			if on == _on_card:
				_let_through(made)
			on.add_child(made)
	return parts


static func _let_through(part: Control) -> void:
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in part.get_children():
		if child is Control:
			_let_through(child)


func _made(part: Array) -> Control:
	match part[0]:
		"title":
			var title := PhonePanel.words(part[1], Chunky.TITLE, Brush.LIGHT, INNER if part[2] == "" else INNER - 60.0)
			return Chunky.row([title, Chunky.label(part[2], WORDS, GOOD)], 6) if part[2] != "" else title
		"thing":
			return _thing(part[1], part[2])
		"check":
			return _check(part[1], part[2], part[3])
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


# How full something is.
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
