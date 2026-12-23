class_name ContactsApp
extends VBoxContainer

# The locals whose numbers I've got. Ring one to come by, or to offer them work.

signal back

const EMPTY := "No numbers yet. Have a chat with someone at the rest area, then ask for a number."
const ABOUT := "One call a day to ask someone over. Offering work doesn't count."
const KINDS := {"car": "a car", "ute": "a ute", "caravan": "a caravan", "semi": "a semi"}

# Whose number I'm looking at, or 0 for everyone.
var id := 0
# Only while one of them is open.
var ring_button: ChunkyButton = null
var work_button: ChunkyButton = null
var work_why: PixelLabel = null
var drop_button: ChunkyButton = null
var _is_sure := false
var _shown := []


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_all()


func go_back() -> void:
	if id == 0:
		back.emit()
	else:
		show_all()


# Who I'm looking at, for the phone to come back to.
func where() -> Variant:
	return id


# Back to someone, if they're still in the book. Otherwise the list stays.
func go_to(page: Variant) -> void:
	if page is int and page != 0:
		show_one(page)


func _book() -> Dictionary:
	return Phone.book_of(Session.state, Session.me) if Session.is_in() else {}


func show_all() -> void:
	id = 0
	_clear()
	add_child(PhonePanel.head("Contacts"))
	var book := _book()
	if book.is_empty():
		add_child(PhonePanel.words(EMPTY, Brush.WORDS, Brush.LIGHT))
		return
	add_child(PhonePanel.words(ABOUT))
	# Newest first.
	var ids := book.keys()
	ids.reverse()
	for one in ids:
		# What they drive, or that they work here: a long name leaves no room for both.
		var works := _works_here(one)
		var name := RestTalk.name_of(Session.state, one)
		var row := ChunkyButton.new(_face(one) + [{"words": name if works else "%s, %s" % [name, KINDS.get(book[one].kind, "a car")], "size": Brush.WORDS - 1}]
			+ ([{"words": "Works here", "size": Brush.WORDS - 2}] if works else []), show_one.bind(one))
		row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		add_child(row)


func show_one(who: int) -> void:
	var book := _book()
	if not book.has(who):
		show_all()
		return
	id = who
	_clear()
	var name := RestTalk.name_of(Session.state, who)
	add_child(PhonePanel.head(name))
	add_child(Chunky.row([StaffFaceBig.new(Faces.of(Known.look_of(Session.state, who, book[who].kind))), PhonePanel.words("Drives %s.%s" % [KINDS.get(book[who].kind, "a car"), " Works here." if _works_here(who) else ""], Brush.WORDS, Brush.LIGHT, PhonePanel.SCREEN_WIDTH - 90.0)], 12))
	if not _works_here(who):
		ring_button = ChunkyButton.new([{"words": "Ring: come by"}], func(): Session.ask("ring", {"id": who}), true)
		ring_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		add_child(ring_button)
		var why := Phone.why_no_work(Session.state, who)
		work_button = ChunkyButton.new([{"words": "Ring: offer work"}], func(): Session.ask("offer_work", {"id": who}))
		work_button.disabled = why != ""
		work_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		add_child(work_button)
		work_why = PhonePanel.words(why)
		add_child(work_why)
	drop_button = ChunkyButton.new([{"words": "Delete"}], func():
		if _is_sure:
			Session.ask("drop_contact", {"id": who})
			show_all()
			return
		_is_sure = true
		drop_button.parts = [{"words": "Really delete?"}])
	drop_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(drop_button)


func _clear() -> void:
	for part in get_children():
		remove_child(part)
		part.queue_free()
	ring_button = null
	work_button = null
	work_why = null
	drop_button = null
	_is_sure = false
	_shown = []


static func _works_here(who: int) -> bool:
	return Session.state.get("staff", {}).values().any(func(one): return one.get("look") == who)


static func _face(who: int) -> Array:
	return [{"picture": Faces.of(Known.look_of(Session.state, who, Phone._kind_of(Session.state, who)))}]


# Shows the list again when the book changes, and whether work can be offered when that changes.
func refresh() -> void:
	if not Session.is_in():
		return
	var book := _book()
	var now := [book.keys(), Session.state.get("staff", {}).keys(), Phone.why_no_work(Session.state, id) if id != 0 else ""]
	if _shown.is_empty():
		_shown = now
	if now == _shown:
		return
	_shown = now
	if id == 0:
		show_all()
	else:
		show_one(id)


# Their face, twice as big.
class StaffFaceBig extends Control:
	var _picture: Texture2D

	func _init(picture: Texture2D) -> void:
		_picture = picture
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _ready() -> void:
		custom_minimum_size = _picture.get_size() * Brush.new(self).each * 2.0

	func _draw() -> void:
		draw_texture_rect(_picture, Rect2(Vector2.ZERO, _picture.get_size() * Brush.new(self).each * 2.0), false)
