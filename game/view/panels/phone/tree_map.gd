class_name TreeMap
extends Control

# The stop's tree, drawn: a branch down each column, its nodes in order, and links from each to what needs it, in the
# colour of the branch they come from. A capstone, like the Café, is a bar along the bottom that every branch runs down to.
# TreeApp says what to show, and it only draws again when that changes. Clicking a node picks it.
# A node that can take points has a minus and a plus in it. They only change the number it shows, and nothing's put in or
# taken out till Confirm is pressed under it. One node's changed at a time. One that's locked again with points in it, as
# the Café can be, has them too, but they only come out.

signal picked(node: String)
# Confirm was pressed: points to put in, or below 0 to take out.
signal confirmed(node: String, many: int)

const COLORS := {"shop": Color("f2c14e"), "kitchen": Color("ff8a75"), "garden": Color("8fd694"), "making": Color("d9a074"), "yard": Color("8fb4d9"), "comfort": Color("cf9fe0"), "metal": Color("e2703a")}
const ICONS := {"shop": "sign", "kitchen": "fruit_cup", "garden": "watering_can", "making": "hammer", "yard": "path", "comfort": "camp_chair", "metal": "copper_bars"}
const WORDS := Brush.WORDS - 2
const UNKNOWN := "?"
# In chunky pixels: the way down beside each branch, under each row for links across, and the least and most of a node.
const GUTTER := 5.0
const GAP := 9.0
const GAP_MOST := 16.0
const LEAST := 9.0
const MOST := Vector2(56.0, 26.0)
const CAPSTONE := 17.0
# How far apart links side by side are, in chunky pixels.
const TRACK := 2.0
# A branch is never more nodes across than this: any more go down a row.
const LANES := 2
const NOT_YET := Color(0.55, 0.55, 0.6)
# Later chapters' nodes: nearly black.
const FAR := Color("100d18")
const FAR_EDGE := Color("2e2a3c")
const FAR_WORDS := Color("7d7893")
# How wide the minus and the plus are, in chunky pixels, or as much less as leaves room for the number between them.
const PAD := 11.0
const PAD_LEAST := 7.0
const SIGN := 5.0
# Held down, one goes again after this long, then quicker and quicker.
const HOLDS_AFTER := 0.35
const AGAIN_AFTER := 0.13
const QUICKEST := 0.03
# How long the number waits for the host to say it's in.
const WAITS := 2.0
const TAKING := Color("ff8a75")
const PUT := "Confirm +%d"
const TAKE := "Confirm -%d"
const FULL := "Confirm %s%d: %d/%d"
const OPENS_IT := "Confirm: open it"
const TICK := ["......#", ".....##", "#...##.", "##.##..", ".###...", "..#...."]

# Where the pictures of builds are drawn: Main's, so they outlive the phone. Without it there are none.
static var shots: Node = null

# {node: {at: Unlocks.OPEN, NEXT or LATER, is_far: a later chapter's, in, cost, shows: what's pictured or ""}}.
var nodes := {}:
	set(value):
		if nodes != value:
			var is_same_tree := nodes.keys() == value.keys()
			# What I asked for has been done.
			if _waits > 0.0 and (not value.has(changing) or value[changing].in != nodes[changing].in or value[changing].at != nodes[changing].at):
				_put_back()
			nodes = value
			if not is_same_tree:
				_lay_out()
			_still_fits()
			queue_redraw()
# What the stop has to spend.
var to_spend := 0:
	set(value):
		if to_spend != value:
			to_spend = value
			_still_fits()
			queue_redraw()
# The node whose number I've changed, or "", and by how much.
var changing := ""
var change := 0
var confirm := ChunkyButton.new([], _confirm, true)
var picked_node := "":
	set(value):
		if picked_node != value:
			picked_node = value
			queue_redraw()
# The one pointed at, or "", and which of its two signs: -1, 1, or 0 for neither.
var pointed := ""
var _sign := 0
# The sign being held down, how long till it goes again, and how many times it has.
var _held := 0
var _until := 0.0
var _times := 0
# How long there is left to wait for the host, once it's been asked.
var _waits := 0.0
# {node: its Rect2}, {branch: its Rect2 from top to bottom}, and [{from, to, line}] for each link.
var _rects := {}
var _columns := {}
var _links := []
var _each := 2.0
var _head := 0.0
var _has_names := false


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_notify_transform(true)
	resized.connect(_lay_out)
	mouse_exited.connect(_point_at.bind("", 0))
	confirm.visible = false
	confirm.pad = Vector2(9.0, 5.0)
	add_child(confirm)


func _ready() -> void:
	get_window().size_changed.connect(_lay_out)
	_lay_out()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_held = 0


func rect_of(node: String) -> Rect2:
	return _rects.get(node, Rect2())


# {node: Vector2i(lane, row)} for a branch's nodes: each a row below the last of its own branch it needs, straight under it
# if there's room, and never level with or above what it needs on another branch, so links always run down.
static func spots(branch: String, shown: Array) -> Dictionary:
	var out := {}
	for node: String in shown:
		if Unlocks.branch_of(node) != branch:
			continue
		var at := Vector2i.ZERO
		for before: String in Unlocks.NODES[node].after:
			if out.has(before) and out[before].y >= at.y:
				at = out[before] + Vector2i(0, 1)
			elif not out.has(before):
				at.y = maxi(at.y, _depth(before) + 1)
		while at in out.values():
			at = Vector2i(at.x + 1, at.y) if at.x + 1 < LANES else Vector2i(0, at.y + 1)
		out[node] = at
	return out


# How many nodes come before one, along the longest way down to it: its row, or near enough, on its own branch.
static func _depth(node: String) -> int:
	return Unlocks.NODES[node].after.reduce(func(most, before): return maxi(most, _depth(before) + 1), 0)


func _lay_out() -> void:
	if not is_inside_tree():
		return
	_each = Brush.new(self).each
	_rects = {}
	_columns = {}
	_links = []
	var at := {}
	var lanes := {}
	var rows := 1
	for branch: String in Unlocks.BRANCHES:
		var mine := spots(branch, nodes.keys())
		at.merge(mine)
		lanes[branch] = mine.values().reduce(func(most, spot): return maxi(most, spot.x + 1), 1)
		rows = mine.values().reduce(func(most, spot): return maxi(most, spot.y + 1), rows)
	var all_lanes: int = lanes.values().reduce(func(sum, many): return sum + many, 0)
	var capstones := nodes.keys().filter(func(node): return Unlocks.NODES[node].has("capstone"))
	var lane := (size.x - GUTTER * _each * Unlocks.BRANCHES.size()) / all_lanes
	# Names go under the heads' icons only if they all fit.
	var line := Brush.words_size("Ag", -1.0, WORDS).y
	_has_names = Unlocks.BRANCHES.all(func(branch): return Brush.words_size(branch.capitalize(), -1.0, WORDS).x <= lane * lanes[branch] + GUTTER * _each - 1.0)
	_head = 13.0 * _each + (line if _has_names else 0.0) + _each * 2.0
	var under := capstones.size() * (CAPSTONE + GAP / 2.0) * _each
	var room := size.y - _head - under
	var high := clampf(floorf(room / rows - GAP * _each), LEAST * _each, MOST.y * _each)
	var gap := clampf(floorf((room - high * rows) / rows), GAP * _each, GAP_MOST * _each)
	custom_minimum_size.y = _head + under + rows * (LEAST + GAP) * _each
	var x := 0.0
	for branch: String in Unlocks.BRANCHES:
		var wide: float = GUTTER * _each + lane * lanes[branch]
		_columns[branch] = Rect2(x, 0.0, wide, _head + rows * (high + gap))
		for node: String in at:
			if Unlocks.branch_of(node) == branch:
				var box := Vector2(minf(lane - _each * 1.5, MOST.x * _each), high)
				var middle := Vector2(x + GUTTER * _each + lane * (at[node].x + 0.5), _head + (high + gap) * at[node].y)
				_rects[node] = Rect2((middle - Vector2(box.x / 2.0, 0.0)).round(), box.round())
		x += wide
	var top := _head + rows * (high + gap)
	for node: String in capstones:
		_rects[node] = Rect2(Vector2(0.0, top).round(), Vector2(size.x, CAPSTONE * _each).round())
		top += (CAPSTONE + GAP / 2.0) * _each
	_link_up(at, high, gap)
	_place_confirm()
	queue_redraw()


# Every link's way across and down. Those across share the gap under a row, each on the first track nothing's on there.
func _link_up(at: Dictionary, high: float, gap: float) -> void:
	var taken := {}
	# The height of a way across from one x to another, in the gap under a row.
	var across := func(row: int, from: float, to: float) -> float:
		var used: Array = taken.get_or_add(row, [])
		var low := minf(from, to) - _each * 2.0
		var far := maxf(from, to) + _each * 2.0
		var track := 0
		while used.any(func(one): return one[0] == track and one[1] < far and one[2] > low):
			track += 1
		used.append([track, low, far])
		return _head + (high + gap) * (row + 1) - gap + (1.5 + track * TRACK) * _each
	# In the branch first, so its own links are nearest it.
	for is_across in [false, true]:
		for node: String in at:
			for before: String in Unlocks.NODES[node].after:
				if not at.has(before) or (Unlocks.branch_of(before) != Unlocks.branch_of(node)) != is_across:
					continue
				var from: Rect2 = _rects[before]
				var to: Rect2 = _rects[node]
				# A little off the middle, so they don't run along the branch's own.
				var aside := _each * 3.0 if is_across else 0.0
				var out := from.get_center().x + aside
				var into := to.get_center().x - aside
				var line: Array[Vector2] = [Vector2(out, from.end.y)]
				if at[node].y == at[before].y + 1:
					if not is_equal_approx(out, into):
						var y: float = across.call(at[before].y, out, into)
						line.append_array([Vector2(out, y), Vector2(into, y)])
				else:
					# Past other rows it goes down beside the branch it's heading for.
					var down: float = _columns[Unlocks.branch_of(node)].position.x + _each * 0.5
					var y: float = across.call(at[before].y, out, down)
					var low: float = across.call(at[node].y - 1, down, into)
					line.append_array([Vector2(out, y), Vector2(down, y), Vector2(down, low), Vector2(into, low)])
				line.append(Vector2(into, to.position.y))
				_links.append({"from": before, "to": node, "line": line})
	for node: String in _rects:
		if Unlocks.branch_of(node) != "":
			continue
		for before: String in Unlocks.NODES[node].after:
			if at.has(before):
				var from: Rect2 = _rects[before]
				var down: float = _columns[Unlocks.branch_of(before)].position.x + _each * 2.5
				_links.append({"from": before, "to": node, "line": [Vector2(from.position.x, from.get_center().y), Vector2(down, from.get_center().y), Vector2(down, _rects[node].position.y)]})


func node_at(point: Vector2) -> String:
	for node: String in _rects:
		if _rects[node].grow(_each).has_point(point):
			return node
	return ""


func _point_at(node: String, sign_there: int) -> void:
	if pointed != node or _sign != sign_there:
		pointed = node
		_sign = sign_there
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if node != "" else Control.CURSOR_ARROW
		queue_redraw()


# How wide a node's minus and plus are.
func _pad(node: String) -> float:
	var wide: float = _rects[node].size.x
	return minf(clampf(floorf(wide / _each / 4.0), PAD_LEAST, PAD) * _each, floorf(wide / 2.0))


# The minus's or the plus's box in a node.
func sign_rect(node: String, sign_there: int) -> Rect2:
	var rect: Rect2 = _rects[node]
	var wide := _pad(node)
	return Rect2(Vector2(rect.position.x if sign_there < 0 else rect.end.x - wide, rect.position.y), Vector2(wide, rect.size.y))


# Which sign is at a point in a node: -1, 1, or 0 for neither.
func _sign_at(node: String, point: Vector2) -> int:
	if not _has_signs(node):
		return 0
	# As easy to hit from just outside as the node is.
	return -1 if point.x < sign_rect(node, -1).end.x else 1 if point.x >= sign_rect(node, 1).position.x else 0


# Whether points can go in a node, or come out.
func _has_signs(node: String) -> bool:
	return nodes.has(node) and (nodes[node].at == Unlocks.NEXT or nodes[node].at == Unlocks.LATER and nodes[node].in > 0)


# How many points a node shows, with what I've changed.
func shown_in(node: String) -> int:
	return nodes[node].in + (change if node == changing else 0)


# How much is in a node, with what it costs if that fits, or "" when neither does. TreeApp's card says both.
func _number_in(node: String) -> String:
	var room: Vector2 = _rects[node].size - Vector2(_pad(node) * 2.0 + _each * 2.0, _each * 4.0)
	if Unlocks.branch_of(node) == "" or Brush.capital(WORDS) > room.y:
		return ""
	for words: String in ["%d/%d" % [shown_in(node), nodes[node].cost], str(shown_in(node))]:
		if Brush.words_size(words, -1.0, WORDS).x <= room.x:
			return words
	return ""


# Whether a node's number can go down, or up.
func _can(node: String, way: int) -> bool:
	return shown_in(node) > 0 if way < 0 else shown_in(node) < _most(node)


# The most a node could show: full, or everything there is to spend. A locked one takes no more.
func _most(node: String) -> int:
	if nodes[node].at != Unlocks.NEXT:
		return nodes[node].in
	return maxi(mini(nodes[node].cost, nodes[node].in + to_spend), nodes[node].in)


# Changes a node's number. Another node's change is dropped, as it wasn't confirmed. False if it can't go any further.
func step(node: String, by: int) -> bool:
	if _waits > 0.0 or not _has_signs(node):
		return false
	var was := shown_in(node)
	var now := clampi(was + by, 0, _most(node))
	if now == was:
		return false
	changing = node
	change = now - nodes[node].in
	_still_fits()
	queue_redraw()
	return true


# A friend's put some in, or it's open now: what I've changed drops to what still fits.
func _still_fits() -> void:
	if _waits > 0.0:
		return
	if changing != "" and not _has_signs(changing):
		change = 0
	elif changing != "":
		change = clampi(change, -nodes[changing].in, _most(changing) - nodes[changing].in)
	if change == 0:
		changing = ""
	confirm.visible = changing != ""
	if confirm.visible:
		var words := OPENS_IT if change > 0 and shown_in(changing) >= nodes[changing].cost else PUT % change if change > 0 else TAKE % -change
		# Where the node's too small to say it all, this does.
		if words != OPENS_IT and not "/" in _number_in(changing) and Unlocks.branch_of(changing) != "":
			words = FULL % ["+" if change > 0 else "-", absi(change), shown_in(changing), nodes[changing].cost]
		if confirm.parts != [{"words": words, "size": WORDS}]:
			confirm.parts = [{"words": words, "size": WORDS}]
		_place_confirm()


# Under its node, or over it if that's too near the bottom.
func _place_confirm() -> void:
	if changing == "" or not _rects.has(changing):
		return
	var rect: Rect2 = _rects[changing]
	confirm.size = confirm.get_combined_minimum_size()
	var under := rect.end.y + _each
	confirm.position = Vector2(clampf(rect.get_center().x - confirm.size.x / 2.0, 0.0, maxf(size.x - confirm.size.x, 0.0)),
		under if under + confirm.size.y <= size.y else rect.position.y - confirm.size.y - _each).round()


# What the card beside a node keeps clear of: the node, and Confirm if it's there.
func taken_by(node: String) -> Rect2:
	var out := rect_of(node)
	return out.merge(Rect2(confirm.position, confirm.size)) if node == changing and confirm.visible else out


func _confirm() -> void:
	if changing == "":
		return
	# The number stays as it is till the host's heard.
	_waits = WAITS
	confirm.visible = false
	confirmed.emit(changing, change)


# The host wouldn't, so there's nothing to wait for.
func refused() -> void:
	if _waits > 0.0:
		_put_back()
		_still_fits()
		queue_redraw()


func _put_back() -> void:
	_waits = 0.0
	changing = ""
	change = 0


func _process(delta: float) -> void:
	if _waits > 0.0:
		_waits -= delta
		if _waits <= 0.0:
			_put_back()
			_still_fits()
			queue_redraw()
	if _held == 0:
		return
	_until -= delta
	if _until > 0.0:
		return
	_times += 1
	_until = maxf(AGAIN_AFTER * pow(0.9, _times), QUICKEST)
	if not step(pointed, _held):
		_held = 0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# Held, it stays the one being changed.
		if _held == 0:
			var node := node_at(event.position)
			_point_at(node, _sign_at(node, event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			_held = 0
			return
		accept_event()
		var node := node_at(event.position)
		_point_at(node, _sign_at(node, event.position))
		if _sign == 0:
			picked.emit(node)
		elif step(node, _sign * Clicks.times()):
			Sounds.ui("press")
			_held = _sign
			_until = HOLDS_AFTER
			_times = 0
		else:
			Sounds.ui("cant")


func _get_tooltip(at_position: Vector2) -> String:
	# What a node is goes on TreeApp's card.
	if node_at(at_position) != "":
		return ""
	for branch: String in _columns:
		if at_position.y < _head and _columns[branch].has_point(at_position):
			return branch.capitalize()
	return ""


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


func _draw() -> void:
	if nodes.is_empty() or _rects.is_empty():
		return
	var brush := Brush.new(self)
	for branch: String in _columns:
		_draw_head(brush, branch)
	# What the one pointed at or picked needs goes on top, in cream.
	var lit := pointed if pointed != "" else picked_node
	for is_picked in [false, true]:
		for link: Dictionary in _links:
			if (link.to == lit) == is_picked:
				var is_met: bool = nodes[link.from].at == Unlocks.OPEN
				var color: Color = COLORS[Unlocks.branch_of(link.from)]
				_draw_line(link.line, Brush.LIGHT if is_picked else color if is_met else color.darkened(0.75 if nodes[link.to].is_far else 0.4))
	for node: String in _rects:
		if Unlocks.branch_of(node) == "":
			_draw_capstone(brush, node)
		else:
			_draw_node(brush, node)


func _draw_head(brush: Brush, branch: String) -> void:
	var column: Rect2 = _columns[branch]
	var middle := column.position.x + (column.size.x + GUTTER * _each) / 2.0
	var icon := Icons.texture(ICONS[branch])
	brush.picture(icon, Vector2(middle - icon.get_size().x * _each / 2.0, 0.0))
	if _has_names:
		var name := branch.capitalize()
		var wide := Brush.words_size(name, -1.0, WORDS).x
		Brush.write(self, name, Vector2(clampf(middle - wide / 2.0, 0.0, size.x - wide), 13.0 * _each + Brush.line_up(WORDS)), COLORS[branch], WORDS)


func _draw_line(line: Array, color: Color) -> void:
	for i in line.size() - 1:
		var from := Brush.snapped_on(self, line[i])
		var to := Brush.snapped_on(self, line[i + 1])
		draw_rect(Rect2(from.min(to), (from - to).abs() + Vector2.ONE * _each), color)


# Round a box, for the picked one.
func _draw_ring(rect: Rect2) -> void:
	var out := rect.grow(_each * 2.0)
	for edge in [Rect2(out.position, Vector2(out.size.x, _each)), Rect2(out.position.x, out.end.y - _each, out.size.x, _each),
		Rect2(out.position, Vector2(_each, out.size.y)), Rect2(out.end.x - _each, out.position.y, _each, out.size.y)]:
		draw_rect(edge, Brush.LIGHT)


func _box(brush: Brush, node: String, color: Color) -> void:
	var it: Dictionary = nodes[node]
	var rect: Rect2 = _rects[node]
	var fill := color.darkened(0.6) if it.at == Unlocks.OPEN else PlainLook.FIELD
	var edge := color if it.at == Unlocks.OPEN else PlainLook.HIGHLIGHT if it.at == Unlocks.NEXT else PlainLook.FAINT.darkened(0.5)
	if it.is_far:
		fill = FAR
		edge = FAR_EDGE
	brush.box(rect, fill.lightened(0.12) if node == pointed else fill, Brush.LIGHT if node == pointed else edge, true)
	if node == picked_node:
		_draw_ring(rect)


# Open: its picture and a tick. Can be bought: its picture, dimmer, and how full it is. Anything else: only its name,
# or as much of it as fits.
func _draw_node(brush: Brush, node: String) -> void:
	var it: Dictionary = nodes[node]
	var rect: Rect2 = _rects[node]
	_box(brush, node, COLORS[Unlocks.branch_of(node)])
	if not _has_signs(node) and it.at == Unlocks.LATER:
		_write_in(Brush.trimmed(Unlocks.node_name(node), rect.size.x - _each, WORDS), rect, FAR_WORDS if it.is_far else Brush.LIGHT)
		return
	var is_open: bool = it.at == Unlocks.OPEN
	var inside := rect.grow(-_each * 2.0)
	if not is_open:
		_draw_signs(node)
		inside = inside.grow_individual(-_pad(node), 0.0, -_pad(node), 0.0)
		var words := _number_in(node)
		var tall := Brush.capital(WORDS)
		# In a small window there's only room for the number.
		if words == "" or tall <= inside.size.y - _each * 3.0:
			_draw_bar(Rect2(inside.position.x, inside.end.y - _each * 2.0, inside.size.x, _each * 2.0), node)
			inside.size.y -= _each * 3.0
		if words != "":
			# In the middle if there's no room for a picture as well.
			var is_alone := inside.size.y - tall - _each < BuildShot.CELLS.y / Brush.screen_scale()
			_write_in(words, inside if is_alone else Rect2(inside.position.x, inside.end.y - tall, inside.size.x, tall), _number_color(node))
			inside.size.y = 0.0 if is_alone else inside.size.y - tall - _each
	var has_picture: bool = it.shows != "" and is_instance_valid(shots) and _draw_shot(it.shows, inside, Color.WHITE if is_open else NOT_YET)
	if is_open:
		var tick := Vector2(TICK[0].length(), TICK.size()) * _each
		var corner := rect.end - tick - Vector2.ONE * _each * 2.0 if has_picture else rect.get_center() - tick / 2.0
		_draw_tick(corner)


# The picture of a build in the middle of some room, as big as fits in whole pixels. False if it doesn't at all.
func _draw_shot(what: String, room: Rect2, tint: Color) -> bool:
	var screen := Brush.screen_scale()
	var dots := floorf(minf(room.size.x / BuildShot.CELLS.x, room.size.y / BuildShot.CELLS.y) * screen)
	if dots < 1.0:
		return false
	var big := Vector2(BuildShot.CELLS) * dots / screen
	draw_texture_rect(BuildShot.of(what, shots), Rect2(Brush.snapped_on(self, room.get_center() - big / 2.0), big), false, tint)
	return true


func _draw_tick(corner: Vector2) -> void:
	var at := Brush.snapped_on(self, corner)
	for is_edge in [true, false]:
		for y in TICK.size():
			for x in TICK[y].length():
				if TICK[y][x] == "#":
					var dot := Rect2(at + Vector2(x, y) * _each, Vector2.ONE * _each)
					draw_rect(dot.grow(_each) if is_edge else dot, Brush.DARK if is_edge else PlainLook.RATINGS.good)


# The number's green while I'm putting some in, and red while I'm taking some out.
func _number_color(node: String) -> Color:
	return Brush.LIGHT if node != changing else TreeApp.GOOD if change > 0 else TAKING


# The minus on the left and the plus on the right, each in a box of its own, and faint when it can't go that way.
func _draw_signs(node: String) -> void:
	for way: int in [-1, 1]:
		var box := sign_rect(node, way).grow(-_each)
		var can := _can(node, way)
		var is_lit := can and node == pointed and _sign == way
		draw_rect(box, PlainLook.HIGHLIGHT if is_lit else ChunkyButton.LIT if can else Brush.DARK)
		var color := Brush.DARK if is_lit else Brush.LIGHT if can else PlainLook.FAINT.darkened(0.5)
		var corner := Brush.snapped_on(self, box.get_center() - Vector2.ONE * SIGN * _each / 2.0)
		var middle := (SIGN - 1.0) / 2.0 * _each
		draw_rect(Rect2(corner + Vector2(0.0, middle), Vector2(SIGN, 1.0) * _each), color)
		if way > 0:
			draw_rect(Rect2(corner + Vector2(middle, 0.0), Vector2(1.0, SIGN) * _each), color)


# How full it is, with what I'd put in or take out in its own colour.
func _draw_bar(bar: Rect2, node: String) -> void:
	draw_rect(bar, PlainLook.FAINT.darkened(0.6))
	var cost := maxf(nodes[node].cost, 1.0)
	var now := roundf(bar.size.x * clampf(shown_in(node) / cost, 0.0, 1.0))
	var was := roundf(bar.size.x * clampf(nodes[node].in / cost, 0.0, 1.0))
	draw_rect(Rect2(bar.position, Vector2(minf(was, now), bar.size.y)), PlainLook.HIGHLIGHT)
	draw_rect(Rect2(bar.position + Vector2(minf(was, now), 0.0), Vector2(absf(now - was), bar.size.y)), _number_color(node))


# Its name, and a light for each branch it needs.
func _draw_capstone(brush: Brush, node: String) -> void:
	var it: Dictionary = nodes[node]
	var rect: Rect2 = _rects[node]
	_box(brush, node, PlainLook.HIGHLIGHT)
	var needs: Array = Unlocks.NODES[node].after
	var icon := 13.0 * _each
	var lights := needs.size() * icon + (needs.size() - 1) * _each
	var name := Unlocks.node_name(node)
	if _has_signs(node):
		_draw_signs(node)
		name += "  %d/%d" % [shown_in(node), it.cost]
	var wide := Brush.words_size(name).x
	var has_name := wide + lights + _each * 8.0 <= rect.size.x
	var x := rect.position.x + (rect.size.x - lights - (wide + _each * 4.0 if has_name else 0.0)) / 2.0
	if has_name:
		_write_in(name, Rect2(x, rect.position.y, wide, rect.size.y), FAR_WORDS if it.is_far else _number_color(node), Brush.WORDS)
		x += wide + _each * 4.0
	for before: String in needs:
		var is_met: bool = nodes.get(before, {}).get("at", Unlocks.LATER) == Unlocks.OPEN
		brush.picture(Icons.texture(ICONS[Unlocks.branch_of(before)]), Vector2(x, rect.position.y + (rect.size.y - icon) / 2.0), Color.WHITE if is_met else Color(0.35, 0.33, 0.42))
		x += icon + _each
	if _has_signs(node):
		_draw_bar(Rect2(rect.position.x + _pad(node), rect.end.y - _each * 2.0, rect.size.x - _pad(node) * 2.0, _each), node)


func _write_in(text: String, rect: Rect2, color: Color, font_size := WORDS) -> void:
	var need := Brush.words_size(text, -1.0, font_size)
	Brush.write(self, text, Vector2(rect.get_center().x - need.x / 2.0, rect.get_center().y + Brush.capital(font_size) / 2.0), color, font_size)
