extends "res://tests/helper.gd"

# The Storage app warns of food that goes off before tomorrow and of rotten food, and the map marks the storage.


const ROOM := UiSize.LEAST_ROOM - Vector2.ONE * Hud.MARGIN * 2.0
const AT := Vector2i(10, 10)

var _was := []
var _window := []
# What the app asked for, as [action, args].
var asked := []


# A real window, the smallest there is, with a unit to each pixel, so words are as big as they would be.
func in_session() -> void:
	var root: Window = Engine.get_main_loop().root
	_window = [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	start([SAM, JO])
	clear_land()
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	asked = []
	StorageApp.copied = null
	StorageApp.has_copied = false


func leave_session() -> void:
	var root: Window = Engine.get_main_loop().root
	root.size = _window[0]
	root.content_scale_size = _window[1]
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]
	StorageApp.copied = null
	StorageApp.has_copied = false


func put(what: String, cell: Vector2i, takes: Variant = null) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	if takes != null:
		build.takes = takes
	land.change({"do": "build", "id": id, "build": build})
	return id


# Sized and placed as Main does it, once it's finished turning, with what it asks written down as well as asked.
func opened() -> PhonePanel:
	var tree: SceneTree = Engine.get_main_loop()
	var phone := PhonePanel.new(PhonePanel.STORAGE)
	tree.root.add_child(phone)
	await tree.create_timer(PhonePanel.TURN_SECONDS + 0.1).timeout
	for frame in 3:
		laid(phone)
		await tree.process_frame
	laid(phone)
	phone.storage().ask = func(action: String, args: Dictionary) -> void:
		asked.append([action, args.duplicate(true)])
		Session.ask(action, args)
	return phone


func laid(phone: PhonePanel) -> void:
	phone.room = ROOM
	phone.fit(ROOM)
	phone.reset_size()
	phone.position = ((ROOM - phone.size) / 2.0).round().max(Vector2.ZERO)


# Picked, and laid out again.
func picks(phone: PhonePanel, ids: Array) -> StorageApp:
	var app := phone.storage()
	app.pick(ids)
	for frame in 3:
		app.refresh()
		laid(phone)
		await Engine.get_main_loop().process_frame
	return app


func frames(many := 2) -> void:
	for i in many:
		await Engine.get_main_loop().process_frame


# On screen, at a size, looking at a spot.
func shown_map(at: Vector2) -> StorageMap:
	var map := StorageMap.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.size = Vector2(600.0, 400.0)
	await frames()
	map.look_at(at)
	return map


func clock_at(hour: float) -> void:
	land.state.day = 2
	land.state.hour = hour
	Ages.set_clock(land.state)


func stack(item: String, many: int, off := -1.0, day := 2) -> Dictionary:
	var slot := {"item": item, "count": many, "day": day}
	if off >= 0.0:
		slot["off"] = off
		slot["at"] = "shelf"
	return slot


func test_goes_off_soon_counts(t):
	start([SAM])
	clock_at(14.0)
	var slots := [stack("lettuces", 3, Ages.now + 10.0), stack("tomatoes", 2, Ages.now + 50.0), null]
	t.eq(Ages.goes_off_soon(slots, "shelf"), 3, "three lettuces go off before 6:00, the tomatoes keep")
	t.eq(Ages.goes_off_soon([stack("lettuces", 1, Ages.now + 16.5)], "shelf"), 0, "just after 6:00 is fine")
	clock_at(3.0)
	t.eq(Ages.goes_off_soon([stack("lettuces", 1, Ages.now + 2.0)], "shelf"), 1, "before 6:00 the same morning")
	t.eq(Ages.rotten_in([stack("rotten_food", 4), stack("lettuces", 2, Ages.now + 1.0)]), 4, "rotten counted")


func test_dish_rule(t):
	start([SAM])
	clock_at(14.0)
	t.eq(Ages.goes_off_soon([stack("garden_salad", 2, -1.0, 2)], "fridge"), 0, "made today, in a fridge")
	t.eq(Ages.goes_off_soon([stack("garden_salad", 2, -1.0, 1)], "fridge"), 2, "made yesterday")
	t.eq(Ages.goes_off_soon([stack("garden_salad", 2, -1.0, 2)], "shelf"), 2, "on a shelf")


func lines(app: StorageApp) -> Array:
	return app.words_shown().filter(func(words): return "before tomorrow" in words or words.begins_with("%d rotten" % 0) or "rotten." in words)


func test_app_shows_the_lines(t):
	in_session()
	clock_at(14.0)
	var id := put("crate", AT)
	Bag.put(land.state.builds[id].slots, "lettuces", 3, {"day": 2, "off": Ages.now + 10.0, "at": "shelf"})
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [id])
	t.ok("3 go off before tomorrow." in app.words_shown(), "three: %s" % [app.words_shown()])
	land.state.builds[id].slots[0].count = 1
	app = await picks(phone, [id])
	t.ok("1 goes off before tomorrow." in app.words_shown(), "one: %s" % [app.words_shown()])
	land.state.builds[id].slots[1] = {"item": "rotten_food", "count": 2}
	app = await picks(phone, [id])
	t.ok("2 rotten. Build a bin to throw it out." in app.words_shown(), "no bin: %s" % [app.words_shown()])
	put("bin", AT + Vector2i(4, 0))
	app = await picks(phone, [id])
	t.ok("2 rotten. Throw it in a bin." in app.words_shown(), "a bin: %s" % [app.words_shown()])
	var warn: Array = app.panel.find_children("*", "PixelLabel", true, false).filter(func(l: PixelLabel) -> bool: return l.text.ends_with("in a bin."))
	t.eq(warn.size(), 1, "one line says it")
	t.eq(warn[0].color if not warn.is_empty() else null, StorageMap.STRAY, "in the strays colour")
	phone.free()
	leave_session()


func test_sums_carry_the_oldest(t):
	in_session()
	clock_at(14.0)
	var one := put("crate", AT)
	var two := put("crate", AT + Vector2i(2, 0))
	land.state.builds[one].slots[0] = stack("lettuces", 2, Ages.now + 30.0, 2)
	land.state.builds[two].slots[0] = stack("lettuces", 1, Ages.now + 5.0, 1)
	var phone: PhonePanel = await opened()
	var app: StorageApp = await picks(phone, [one, two])
	t.eq(app.stacks.slots.size(), 1, "one summed row")
	t.eq(app.stacks.slots[0].count, 3, "three")
	t.eq(app.stacks.slots[0].day, 1, "the older day")
	t.eq(app.stacks.slots[0].off, Ages.now + 5.0, "the earlier off")
	phone.free()
	leave_session()


func test_map_marks_the_crate(t):
	in_session()
	clock_at(14.0)
	var crate := put("crate", AT)
	var planks := put("wood_stockpile", AT + Vector2i(4, 0))
	var fridge := put("fridge", AT + Vector2i(8, 0))
	land.state.builds[crate].slots[0] = stack("lettuces", 2, Ages.now + 5.0)
	land.state.builds[planks].slots[0] = {"item": "planks", "count": 5}
	land.state.builds[fridge].slots[0] = stack("garden_salad", 3, -1.0, 1)
	var map: StorageMap = await shown_map(Vector2(15.0, 12.0))
	map.queue_redraw()
	await frames()
	t.eq(map.warned(), [crate], "only the crate; yesterday's plates in a fridge don't")
	land.state.builds[planks].slots[1] = {"item": "rotten_food", "count": 1}
	map.queue_redraw()
	await frames()
	t.eq(map.warned(), [crate, planks], "rotten food turns it on")
	map.free()
	leave_session()
