class_name PeopleList
extends Control

# Who's here, at the bottom left: me, the other players, then the staff who are on, each with their face, what they're doing
# and, for staff, when they knock off. A click on its heading folds it away. Only the heading takes the mouse, so the land under the rest can still be
# clicked. It's worked out twice a second and drawn again only when what it says changes.

signal folded(is_folded: bool)

const WORDS := Brush.WORDS - 2
const PAD := Vector2(9.0, 6.0)
const BETWEEN := 10.0
const LOOKS_EVERY := 0.5
const HEADING := "Who's here: %d"
const MORE := "and %d more"
const UNTIL := "until %s"
const FOLD := "Click to fold this away"
const UNFOLD := "Click to see what everyone's doing"
# Names and doings are never cut narrower than this many letters.
const LEAST := 6
# Walked at least this far between two looks: on the move.
const MOVED := 0.3
# Never over more of the screen's height than this.
const MOST_HIGH := 0.5

var is_folded := false:
	set(value):
		is_folded = value
		_looked = INF

var _head := Control.new()
var _looked := INF
# As rows gives them.
var _rows := []
# The rows as drawn, cut short, and how wide each column is.
var _drawn := []
var _widths := [0.0, 0.0, 0.0]
# What it was last fitted for.
var _fitted := []
# {player: where they were at the last look}, and {player: [words, seconds left]} of what they were just doing.
var _were := {}
var _just := {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_head.gui_input.connect(_on_head)
	for changed in [_head.mouse_entered, _head.mouse_exited]:
		changed.connect(queue_redraw)
	add_child(_head)


# A new game: nobody here is anyone from the last.
func forget() -> void:
	visible = false
	_looked = INF
	_rows = []
	_were.clear()
	_just.clear()


func _on_head(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		is_folded = not is_folded
		folded.emit(is_folded)
		_head.accept_event()


# Each frame. bar is the hotbar's room, highest how far up it may go, and panel an open panel, which it's never on top of.
func step(delta: float, folks: Folks, is_shown: bool, bar: Rect2, highest: float, panel: Rect2) -> void:
	_looked += delta
	if _looked >= LOOKS_EVERY:
		_rows = _look(folks, minf(_looked, 60.0))
		_looked = 0.0
	if not is_shown or _rows.is_empty():
		visible = false
		return
	var beside := floorf(bar.position.x - Hud.MARGIN - Hud.GAP)
	var half := floorf(bar.get_center().x - Hud.MARGIN - Hud.GAP * 2.0)
	var bottom := get_parent_area_size().y - Hud.MARGIN
	var fit := [_rows, is_folded, beside, half, bottom, highest, bar.position.y, Brush.screen_scale()]
	if fit != _fitted:
		_fitted = fit
		highest = maxf(highest, roundf(get_parent_area_size().y * (1.0 - MOST_HIGH)))
		# Beside the hotbar if it can be read there, or else over it, short of the middle, where I am.
		if not _fit_in(beside, bottom - highest):
			bottom = bar.position.y - Hud.GAP
			_fit_in(half, bottom - highest)
		position = Vector2(Hud.MARGIN, bottom - size.y).round()
		_head.size = Vector2(size.x, _line() + PAD.y * 2.0)
		_head.tooltip_text = UNFOLD if is_folded else FOLD
		queue_redraw()
	visible = not get_rect().intersects(panel)


# [{look, name, doing, until}] for everyone, me first.
func _look(folks: Folks, seconds: float) -> Array:
	if not Session.is_in():
		return []
	var state := Session.state
	var out := []
	for player: String in PlayersPage.in_order():
		var heard := folks.heard_of(player)
		var at: Variant = heard.get("position")
		var has_moved: bool = at is Vector2 and _were.get(player) is Vector2 and at.distance_to(_were[player]) > MOVED
		_were[player] = at
		var doing := Doings.player_words(state, player, heard, has_moved)
		if Doings.lingers(doing):
			_just[player] = [doing, Doings.LINGERS]
		elif _just.has(player):
			_just[player][1] -= seconds
			if _just[player][1] <= 0.0:
				_just.erase(player)
			elif doing in [Doings.WALKING, Doings.IDLE]:
				doing = _just[player][0]
		out.append({"look": state.people[player].look, "name": player, "doing": doing, "until": ""})
	var on := Session.staff_doings()
	var firsts := out.map(func(row): return Names.first_of(row.name)) + on.keys().map(func(name): return Names.first_of(name))
	for name in on:
		var one: Variant = state.get("staff", {}).get(name)
		if not one is Dictionary:
			continue
		# First names will do, unless two here share one.
		var first := Names.first_of(name)
		out.append({"look": Known.look_of(state, one.look, "car"), "name": first if firsts.count(first) < 2 else name, "doing": Doings.staff_words(on[name]),
			"until": UNTIL % StaffTab.clock(one.end) if on[name] != "leaving" else ""})
	return out


func _line() -> float:
	return Brush.words_size("Ag", -1.0, WORDS).y


static func _wide(text: String) -> float:
	return Brush.words_size(text, -1.0, WORDS).x


# Faces are drawn in the letters' own dots, smaller than elsewhere, so ten friends fit.
func _face_size() -> Vector2:
	return Faces.of(_rows[0].look).get_size() * Brush.dot(WORDS) / Brush.screen_scale()


# Cuts the rows to fit this room and sizes the list to them. Gives whether what everyone's doing could be kept whole.
func _fit_in(wide: float, high: float) -> bool:
	var heading := _wide(HEADING % _rows.size()) + BETWEEN + _wide("+")
	var line := _line()
	var each := maxf(line, _face_size().y)
	_drawn = []
	_widths = [0.0, 0.0, 0.0]
	size = Vector2(heading + PAD.x * 2.0, line + PAD.y * 2.0).ceil()
	if is_folded:
		return size.x <= wide
	size.y += PAD.y * 0.5
	var room := floori((high - size.y) / each)
	if room < 1:
		return true
	# The last line says how many more there are.
	var most := _rows.size() if _rows.size() <= room else room - 1
	_drawn = _rows.slice(0, most).map(func(row): return [row.name, row.doing, row.until])
	for row: Array in _drawn:
		for i in 3:
			_widths[i] = maxf(_widths[i], _wide(row[i]))
	var is_whole := true
	for i in [0, 1]:
		var over := _across() + PAD.x * 2.0 - wide
		if over <= 0.0:
			break
		is_whole = is_whole and i == 0
		_widths[i] = maxf(_widths[i] - over, _wide("n".repeat(LEAST) + "…"))
		for row: Array in _drawn:
			if _wide(row[i]) > _widths[i]:
				row[i] = Brush.trimmed(row[i], _widths[i], WORDS)
	if most < _rows.size():
		_drawn.append([MORE % (_rows.size() - most)])
	size = Vector2(maxf(size.x, _across() + PAD.x * 2.0), size.y + each * _drawn.size()).ceil()
	return is_whole and size.x <= wide


func _across() -> float:
	return _face_size().x + BETWEEN * 0.6 + _widths[0] + BETWEEN + _widths[1] + (BETWEEN + _widths[2] if _widths[2] > 0.0 else 0.0)


func _draw() -> void:
	var brush := Brush.new(self)
	brush.box(Rect2(Vector2.ZERO, size))
	var line := _line()
	var up := Brush.line_up(WORDS)
	var is_lit := _head.get_rect().has_point(get_local_mouse_position()) and _head.is_visible_in_tree()
	var ink := PlainLook.HIGHLIGHT if is_lit else Brush.LIGHT
	Brush.write(self, HEADING % _rows.size(), PAD + Vector2(0.0, up), ink, WORDS)
	Brush.write(self, "+" if is_folded else "-", Vector2(size.x - PAD.x - _wide("+"), PAD.y + up), ink, WORDS)
	var face := _face_size()
	var each := maxf(line, face.y)
	var y := PAD.y + line + PAD.y * 0.5
	for i in _drawn.size():
		var row: Array = _drawn[i]
		var at := y + (each - line) / 2.0 + up
		if row.size() == 1:
			Brush.write(self, row[0], Vector2(PAD.x, at), PlainLook.FAINT, WORDS)
		else:
			draw_texture_rect(Faces.of(_rows[i].look), Rect2(Brush.snapped_on(self, Vector2(PAD.x, y + (each - face.y) / 2.0)), face), false)
			var x := PAD.x + face.x + BETWEEN * 0.6
			for column in 3:
				if row[column] != "":
					Brush.write(self, row[column], Vector2(x, at), Brush.LIGHT if column == 0 else PlainLook.FAINT, WORDS)
				x += _widths[column] + BETWEEN
		y += each
