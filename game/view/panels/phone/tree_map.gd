class_name TreeMap
extends Control

# The stop's tree, drawn: a branch down each column, its nodes in order, and links from each to what needs it, in the
# colour of the branch they come from. A capstone, like the Café, is a bar along the bottom that every branch runs down to.
# TreeApp says what to show, and it only draws again when that changes. Clicking a node picks it.

signal picked(node: String)

const COLORS := {"shop": Color("f2c14e"), "kitchen": Color("ff8a75"), "garden": Color("8fd694"), "making": Color("d9a074"), "yard": Color("8fb4d9"), "comfort": Color("cf9fe0"), "metal": Color("e2703a")}
const ICONS := {"shop": "sign", "kitchen": "fruit_cup", "garden": "watering_can", "making": "hammer", "yard": "path", "comfort": "camp_chair", "metal": "copper_bars"}
const WORDS := Brush.WORDS - 2
const UNKNOWN := "?"
# In chunky pixels: the way down beside each branch, under each row for links across, and the least and most of a node.
const GUTTER := 5.0
const GAP := 9.0
const GAP_MOST := 16.0
const LEAST := 9.0
const MOST := Vector2(40.0, 26.0)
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
const TICK := ["......#", ".....##", "#...##.", "##.##..", ".###...", "..#...."]

# Where the pictures of builds are drawn: Main's, so they outlive the phone. Without it there are none.
static var shots: Node = null

# {node: {at: Unlocks.OPEN, NEXT or LATER, is_far: a later chapter's, in, cost, shows: what's pictured or "", tip}}.
var nodes := {}:
	set(value):
		if nodes != value:
			var is_same_tree := nodes.keys() == value.keys()
			nodes = value
			if not is_same_tree:
				_lay_out()
			queue_redraw()
var picked_node := "":
	set(value):
		if picked_node != value:
			picked_node = value
			queue_redraw()
var _hover := ""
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
	mouse_exited.connect(_point_at.bind(""))


func _ready() -> void:
	get_window().size_changed.connect(_lay_out)
	_lay_out()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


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


func _point_at(node: String) -> void:
	if _hover != node:
		_hover = node
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if node != "" else Control.CURSOR_ARROW
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at(node_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var node := node_at(event.position)
		if node != "":
			accept_event()
			picked.emit(node)


func _get_tooltip(at_position: Vector2) -> String:
	var node := node_at(at_position)
	if nodes.has(node):
		return nodes[node].tip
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
	# What the picked node needs goes on top, in cream.
	for is_picked in [false, true]:
		for link: Dictionary in _links:
			if (link.to == picked_node) == is_picked:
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
	brush.box(rect, fill.lightened(0.12) if node == _hover else fill, Brush.LIGHT if node == _hover else edge, true)
	if node == picked_node:
		_draw_ring(rect)


# Open: its picture and a tick. Can be bought: its picture, dimmer, and how full it is. Anything else: only its name,
# or as much of it as fits.
func _draw_node(brush: Brush, node: String) -> void:
	var it: Dictionary = nodes[node]
	var rect: Rect2 = _rects[node]
	_box(brush, node, COLORS[Unlocks.branch_of(node)])
	if it.at == Unlocks.LATER:
		_write_in(Brush.trimmed(Unlocks.node_name(node), rect.size.x - _each, WORDS), rect, FAR_WORDS if it.is_far else Brush.LIGHT)
		return
	var is_open: bool = it.at == Unlocks.OPEN
	var inside := rect.grow(-_each * 2.0)
	if not is_open:
		var bar := Rect2(inside.position.x, inside.end.y - _each * 2.0, inside.size.x, _each * 2.0)
		_draw_bar(bar, it)
		inside.size.y -= _each * 3.0
		# How much is in it, or only its cost, if that's all that fits.
		var words := "%d/%d" % [it.in, it.cost]
		if Brush.words_size(words, -1.0, WORDS).x > rect.size.x - _each * 2.0:
			words = str(it.cost)
		var tall := Brush.capital(WORDS)
		if Brush.words_size(words, -1.0, WORDS).x <= rect.size.x - _each * 2.0 and tall <= inside.size.y:
			# In the middle if there's no room for a picture as well.
			var is_alone := inside.size.y - tall - _each < BuildShot.CELLS.y / Brush.screen_scale()
			_write_in(words, inside if is_alone else Rect2(inside.position.x, inside.end.y - tall, inside.size.x, tall), Brush.LIGHT)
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


func _draw_bar(bar: Rect2, it: Dictionary) -> void:
	draw_rect(bar, PlainLook.FAINT.darkened(0.6))
	draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * clampf(it.in / maxf(it.cost, 1.0), 0.0, 1.0)), bar.size.y)), PlainLook.HIGHLIGHT)


# Its name, and a light for each branch it needs.
func _draw_capstone(brush: Brush, node: String) -> void:
	var it: Dictionary = nodes[node]
	var rect: Rect2 = _rects[node]
	_box(brush, node, PlainLook.HIGHLIGHT)
	var needs: Array = Unlocks.NODES[node].after
	var icon := 13.0 * _each
	var lights := needs.size() * icon + (needs.size() - 1) * _each
	var name := Unlocks.node_name(node)
	var wide := Brush.words_size(name).x
	var has_name := wide + lights + _each * 8.0 <= rect.size.x
	var x := rect.position.x + (rect.size.x - lights - (wide + _each * 4.0 if has_name else 0.0)) / 2.0
	if has_name:
		_write_in(name, Rect2(x, rect.position.y, wide, rect.size.y), FAR_WORDS if it.is_far else Brush.LIGHT, Brush.WORDS)
		x += wide + _each * 4.0
	for before: String in needs:
		var is_met: bool = nodes.get(before, {}).get("at", Unlocks.LATER) == Unlocks.OPEN
		brush.picture(Icons.texture(ICONS[Unlocks.branch_of(before)]), Vector2(x, rect.position.y + (rect.size.y - icon) / 2.0), Color.WHITE if is_met else Color(0.35, 0.33, 0.42))
		x += icon + _each
	if it.at == Unlocks.NEXT:
		_draw_bar(Rect2(rect.position.x + _each * 2.0, rect.end.y - _each * 2.0, rect.size.x - _each * 4.0, _each), it)


func _write_in(text: String, rect: Rect2, color: Color, font_size := WORDS) -> void:
	var need := Brush.words_size(text, -1.0, font_size)
	Brush.write(self, text, Vector2(rect.get_center().x - need.x / 2.0, rect.get_center().y + Brush.capital(font_size) / 2.0), color, font_size)
