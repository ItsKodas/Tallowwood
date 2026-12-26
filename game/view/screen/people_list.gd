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
const TO := "to %s"
const FOLD := "Click to fold this away"
const UNFOLD := "Click to see what everyone's doing"
# Names and doings are never cut narrower than this many letters.
const LEAST := 6
# As long as what they're doing usually gets.
const USUAL := "Making garden salads"
# Walked at least this far between two looks: on the move.
const MOVED := 0.3
# Never over more of the screen's height than this.
const MOST_HIGH := 0.6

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
var _shown := []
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


# Each frame. bar is the hotbar's room, lowest and highest how far down and up it may go, and panel an open panel, which it's never on top of. With
# goes_under, it's cut short to fit under the panel if it can be, rather than hidden.
func step(delta: float, folks: Folks, is_shown: bool, bar: Rect2, lowest: float, highest: float, panel: Rect2, goes_under := false) -> void:
	_looked += delta
	if _looked >= LOOKS_EVERY:
		_rows = _look(folks, minf(_looked, 60.0))
		_looked = 0.0
	if not is_shown or _rows.is_empty():
		visible = false
		return
	var fit := [_rows, is_folded, bar, get_parent_area_size(), lowest, highest, Brush.screen_scale(), panel if goes_under else Rect2()]
	if fit != _fitted:
		_fitted = fit
		_place(bar, lowest, highest)
		if goes_under and get_rect().intersects(panel):
			_place(bar, lowest, panel.end.y + Hud.GAP)
	# With no room for even the heading, as in a small window with a long step of the guide, it waits rather than cover anything.
	visible = not get_rect().intersects(panel) and position.y >= minf(highest, roundf(get_parent_area_size().y * (1.0 - MOST_HIGH)))


# Right at the bottom, beside the hotbar, however short their words are cut for it, and without when staff knock off if need be. Only a window too narrow for that has it over the hotbar, short
# of the middle, where I am.
func _place(bar: Rect2, lowest: float, highest: float) -> void:
	var beside := floorf(bar.position.x - Hud.MARGIN - Hud.GAP)
	var half := floorf(bar.get_center().x - Hud.MARGIN - Hud.GAP * 2.0)
	highest = maxf(highest, roundf(get_parent_area_size().y * (1.0 - MOST_HIGH)))
	# [how wide, how high, where its bottom is, how it says when they knock off]. The last's only the heading.
	var best := []
	var most := 0.0
	for way: Array in [[beside, lowest - highest, lowest, UNTIL], [beside, lowest - highest, lowest, TO], [beside, lowest - highest, lowest, ""], [beside, 0.0, lowest, ""]]:
		if way[3] == "" and most > 0.0:
			break
		var score := _fit_in(way[0], way[1], way[3])
		if score > most:
			most = score
			best = way
	if best.is_empty():
		var over := minf(bar.position.y - Hud.GAP, lowest)
		best = [half, over - highest, over, UNTIL]
	_fit_in(best[0], best[1], best[3])
	position = Vector2(Hud.MARGIN, best[2] - size.y).round()
	_head.size = Vector2(size.x, _line() + PAD.y * 2.0)
	_head.tooltip_text = UNFOLD if is_folded else FOLD
	queue_redraw()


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
		out.append({"look": state.people[player].look, "name": player, "doing": doing, "until": "", "is_staff": false})
	var said := Session.staff_doings()
	var staff: Dictionary = state.get("staff", {})
	# Someone let go since the host last said is left out.
	var on := said.keys().filter(func(name): return name is String and staff.get(name) is Dictionary)
	var firsts := out.map(func(row): return Names.first_of(row.name)) + on.map(func(name): return Names.first_of(name))
	for name: String in on:
		var one: Dictionary = staff[name]
		# First names will do, unless two here share one.
		var first := Names.first_of(name)
		out.append({"look": Known.look_of(state, one.look, "car"), "name": first if firsts.count(first) < 2 else name, "doing": Doings.staff_words(said[name]),
			"until": StaffTab.clock(int(one.get("end", 0))) if not said[name] is String or said[name] != "leaving" else "", "is_staff": true})
	return out


func _line() -> float:
	return Brush.words_size("Ag", -1.0, WORDS).y


static func _wide(text: String) -> float:
	return Brush.words_size(text, -1.0, WORDS).x


# Faces are drawn in the letters' own dots, smaller than elsewhere, so ten friends fit.
func _face_size() -> Vector2:
	return Faces.of(_rows[0].look).get_size() * Brush.dot(WORDS) / Brush.screen_scale()


# Cuts the rows to fit this room and sizes the list to them. Gives how good that is: more for each one shown, less for each
# bit of width a usual line would lose, and nothing if it's too wide. What they're doing right now doesn't count, or the list
# would move each time it changed.
func _fit_in(wide: float, high: float, until: String) -> float:
	var heading := _wide(HEADING % _rows.size()) + BETWEEN + _wide("+")
	var line := _line()
	var each := maxf(line, _face_size().y)
	_drawn = []
	_shown = []
	_widths = [0.0, 0.0, 0.0]
	size = Vector2(heading + PAD.x * 2.0, line + PAD.y * 2.0).ceil()
	if is_folded:
		return 1.0 if size.x <= wide else 0.0
	size.y += PAD.y * 0.5
	var room := floori((high - size.y) / each)
	if room < 1:
		return 1.0 if size.x <= wide else 0.0
	# The last line says how many more there are. The last players in go first, then staff: what they're doing is what I'm here to see.
	_shown = _rows.duplicate()
	while _rows.size() > room and _shown.size() > room - 1:
		var out := _shown.size() - 1
		for i in range(_shown.size() - 1, 0, -1):
			if not _shown[i].is_staff:
				out = i
				break
		_shown.remove_at(out)
	_drawn = _shown.map(func(row): return [row.name, row.doing, until % row.until if row.until != "" and until != "" else ""])
	for row: Array in _drawn:
		for i in 3:
			_widths[i] = maxf(_widths[i], _wide(row[i]))
	var cut := maxf(_across() - _widths[1] + _wide(USUAL) + PAD.x * 2.0 - wide, 0.0)
	for i in [0, 1]:
		var over := _across() + PAD.x * 2.0 - wide
		if over <= 0.0:
			break
		_widths[i] = maxf(_widths[i] - over, _wide("n".repeat(LEAST) + "…"))
		for row: Array in _drawn:
			if _wide(row[i]) > _widths[i]:
				row[i] = Brush.trimmed(row[i], _widths[i], WORDS)
	if _shown.size() < _rows.size():
		_drawn.append([MORE % (_rows.size() - _shown.size())])
	size = Vector2(maxf(size.x, _across() + PAD.x * 2.0), size.y + each * _drawn.size()).ceil()
	return 0.0 if size.x > wide else 1.0 + _shown.size() - minf(cut / wide, 0.9)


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
			draw_texture_rect(Faces.of(_shown[i].look), Rect2(Brush.snapped_on(self, Vector2(PAD.x, y + (each - face.y) / 2.0)), face), false)
			var x := PAD.x + face.x + BETWEEN * 0.6
			for column in 3:
				if row[column] != "":
					Brush.write(self, row[column], Vector2(x, at), Brush.LIGHT if column == 0 else PlainLook.FAINT, WORDS)
				x += _widths[column] + BETWEEN
		y += each
