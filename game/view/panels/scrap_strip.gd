class_name ScrapStrip
extends ChunkyPanel

# Taking scrap apart by hand at a scrap bay, in a strip along the bottom of the screen like the hand mill's. The host says which
# piece I'm on (state.hands_on), and gives me the bits once it's apart. Then it goes on to the next piece nobody's on, or with a
# friend beside the bay, asks first, so whoever's quickest doesn't get the lot. Closing it leaves the piece as it was, for anyone.

signal closed

const WIDE := 776.0
const HIGH := 200.0
const LEFT_WIDE := 178.0
const BOARD_SIZE := Vector2(424.0, 150.0)
const ICON_DOTS := 3.0
# An answer that doesn't come in this long is given up on.
const GIVES_UP := 3.0
const ALL_DONE := "That's all of it for now"
const ONE_MORE := "There's another piece here, for you or a friend"

var id: int
var board := ScrapBoard.new()
# The number of the piece on the board, or 0.
var piece := 0
var _play: Callable
# Gives whether a friend's close enough to work at this bay.
var _has_friend: Callable
var _name := Chunky.label("Scrap bay")
var _from := Chunky.paragraph("", LEFT_WIDE, Brush.WORDS - 1, Chunky.FAINT)
var _words := Chunky.paragraph("", LEFT_WIDE, Brush.WORDS - 1)
var _got := Chunky.label("0 bits", Brush.WORDS)
var _icon := TextureRect.new()
var _titles: Array[PixelLabel] = []
var _take: ChunkyButton
var _next_piece: ChunkyButton
# "start" or "done" while the host hasn't answered that yet, and for how long.
var _waiting := ""
var _waited := 0.0
var _worked := 0.0
var _until_next := 0.0
# {item: how many bits of it I've got here}, and which is shown: what's on the board, or was last.
var _made := {}
var _shows := Scrap.BITS
var _bump := 0.0


func _init(build_id: int, play := Callable(), has_friend := Callable()) -> void:
	id = build_id
	_play = play
	_has_friend = has_friend
	_icon.texture = Icons.texture(Scrap.BITS)
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.custom_minimum_size = _icon.texture.get_size() * ICON_DOTS
	var left := Chunky.stack([_name, _from, _words], 8)
	left.custom_minimum_size.x = LEFT_WIDE
	var titles := Chunky.row([], 16)
	for i in 3:
		var title := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
		_titles.append(title)
		titles.add_child(title)
	board.custom_minimum_size = BOARD_SIZE
	board.heard.connect(_sound)
	board.part_done.connect(_part_done)
	board.finished.connect(_finish)
	_take = ChunkyButton.new([{"words": "Take the bits"}], _finish, true)
	_take.visible = false
	_next_piece = ChunkyButton.new([{"words": "Next piece"}], _next, true)
	_next_piece.visible = false
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	var right := Chunky.stack([Chunky.row([_icon, _got], 6), _take, _next_piece, done], 8)
	super([Chunky.row([left, Chunky.stack([titles, board], 5), right], 14)], 12.0)
	custom_minimum_size.y = HIGH
	_show()


func _ready() -> void:
	Session.answered.connect(_hear_answer)
	_next()


func _exit_tree() -> void:
	if Session.answered.is_connected(_hear_answer):
		Session.answered.disconnect(_hear_answer)


# Main calls this as it closes, however that comes about: whatever's on the bench is anyone's again.
func put_away() -> void:
	# Whether or not the host has said I'm on a piece: it may be about to.
	Session.ask("hands_off")


# Whether I'm working at something, for my character to show.
func is_busy() -> bool:
	return board.is_busy()


# Which piece here the host has me on, or 0.
func _mine() -> int:
	var on: Dictionary = Session.state.get("hands_on", {}).get(Session.me, {})
	return on.piece if on.get("id", 0) == id else 0


func _next() -> void:
	if _waiting != "" or piece != 0 or not is_inside_tree():
		return
	_next_piece.visible = false
	var bay: Variant = Session.state.get("builds", {}).get(id)
	if not Scrap.is_bay(bay) or not _is_one_free(bay):
		_say_none()
		return
	# Set first: the host answers before ask returns.
	_waiting = "start"
	_waited = 0.0
	if not Session.ask("scrap_start", {"id": id}):
		_waiting = ""


# Main calls this on changes anywhere.
func refresh() -> void:
	var bay: Variant = Session.state.get("builds", {}).get(id)
	if not bay is Dictionary:
		return
	var mine := _mine()
	if piece == 0:
		if mine != 0 and not Scrap.piece(bay, mine).is_empty():
			_begin(Scrap.piece(bay, mine))
		elif not Session.state.people.get(Session.me, {}).get("seat", {}).is_empty():
			closed.emit()
		elif _waiting == "" and _until_next <= 0.0:
			_go_on()
	elif mine != piece and _waiting != "done" and not Scrap.piece(bay, piece).is_empty():
		# The host has me off it: I was too far away, or worse. With the piece gone too, it's mine, however late the host says so.
		closed.emit()


# On to the next, or with a friend here, the offer of it. Once it's offered it stays that way, or it could start under my mouse
# as they walk off.
func _go_on() -> void:
	var bay: Variant = Session.state.get("builds", {}).get(id)
	var is_free: bool = Scrap.is_bay(bay) and _is_one_free(bay)
	if is_free and (_next_piece.visible or _has_friend.is_valid() and _has_friend.call()):
		_next_piece.visible = true
		_words.text = ONE_MORE
	elif is_free:
		_next()
	else:
		_next_piece.visible = false
		_say_none()


func _say_none() -> void:
	var why := Scrap.why_not(Session.state, id, Session.me) if Session.state.get("builds", {}).has(id) else ""
	_words.text = ALL_DONE if why == Scrap.NOTHING and not _made.is_empty() else why


func _is_one_free(bay: Dictionary) -> bool:
	return Scrap.on(bay).any(func(one): return Homestead.hands_on_by(Session.state, id, one.n) == "")


func _begin(one: Dictionary) -> void:
	_waiting = ""
	_next_piece.visible = false
	piece = one.n
	_worked = 0.0
	_show_got(Scrap.of(one.kind))
	_name.text = Scrap.KINDS[one.kind].name
	_from.text = "Off %s. %s in it" % [one.from, Things.some(Scrap.of(one.kind), one.bits)]
	board.start(one)
	_sound("put_stone", 0.4)
	_show()


# The host lets go of a piece that nothing's happened to for a while.
func _part_done() -> void:
	Session.ask("scrap_on", {"id": id})
	_show()


# It's all apart. The host won't have it sooner than Scrap.LEAST after it was started on, so a very quick one waits for that.
func _finish() -> void:
	if piece == 0 or _waiting != "" or board.part != ScrapBoard.DONE or _worked < Scrap.LEAST + 0.2:
		return
	_take.visible = false
	_waiting = "done"
	_waited = 0.0
	if not Session.ask("scrap_done", {"id": id, "n": piece}):
		_waiting = ""


# How many bits of this I've got here.
func _show_got(item: String) -> void:
	_shows = item
	var many: int = _made.get(item, 0)
	_icon.texture = Icons.texture(item)
	_got.text = "%d %s" % [many, "bit" if many == 1 else "bits"]


# Main tells me the host gave me what was in it.
func scrapped(n: int, many: int) -> void:
	if n != piece:
		return
	_waiting = ""
	piece = 0
	_made[_shows] = _made.get(_shows, 0) + many
	_bump = 1.0
	_show_got(_shows)
	board.clear()
	_until_next = 0.7
	_sound("finished", 0.4)
	_show()


func _hear_answer(action: String, why: String) -> void:
	if action == "scrap_start" and why != "" and _waiting == "start":
		_waiting = ""
		_show()
		_words.text = why
	elif action == "scrap_done" and why != "" and _waiting == "done" and _mine() != piece:
		# The host had let go of me just before I finished, so it's anyone's again, or gone.
		closed.emit()
	elif action == "scrap_done" and why != "" and _waiting == "done":
		# Nowhere to put them: they stay on the bench until there is.
		_waiting = ""
		_take.visible = true
		_words.text = why


func _show() -> void:
	if piece == 0:
		_name.text = "Scrap bay"
		_from.text = ""
	var is_wiring := board.kind == "wiring"
	for i in _titles.size():
		_titles[i].text = ["1 Cut" if is_wiring else "1 Unbolt", "2 Pull", "3 Sort"][i]
		_titles[i].color = PlainLook.HIGHLIGHT if piece != 0 and i == board.part else Chunky.FAINT
	_words.text = board.says()


func _process(delta: float) -> void:
	_waited += delta
	if _waiting != "" and _waited > GIVES_UP:
		var was := _waiting
		_waiting = ""
		if was == "done":
			_take.visible = true
			_words.text = "No answer. Try again"
		else:
			_next_piece.visible = true
			_words.text = "No answer. Try again"
	if piece != 0:
		var before := _worked
		_worked += delta
		if before < Scrap.LEAST + 0.2 and _worked >= Scrap.LEAST + 0.2:
			_finish()
	elif _until_next > 0.0:
		_until_next -= delta
		if _until_next <= 0.0:
			_go_on()
	if _bump > 0.0:
		_bump = maxf(_bump - delta * 4.0, 0.0)
		_icon.pivot_offset = _icon.size / 2.0
		_icon.scale = Vector2.ONE * (1.0 + 0.2 * _bump)


func _sound(name: String, loud: float) -> void:
	if _play.is_valid():
		_play.call(name, loud)
