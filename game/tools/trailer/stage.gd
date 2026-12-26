extends RefCounted

# The trailer's stage: a real game, hosted in the trailer's own save folder, with four mates, no UI, and the host as the
# camera. Scenes set it up through what's here. Built on what the Steam pictures' kits do (docs/branding/steam/).
#
# Nothing here changes the game: it reaches into Main from outside, the way the kits do, and keeps the UI hidden by hiding it
# again after every frame of Main's.

# The mates, two male and two female, each in their own colour, and with their own look.
const MATES := ["Jo", "Sam", "Bec", "Tom"]
const LOOKS := {
	"Jo": {"gender": "male", "skin": "honey", "hair": "curly", "hair_color": "black", "beard": "stubble", "hat": "none", "top": "flannel", "color": "blue", "pants": "jeans", "pants_color": "navy"},
	"Sam": {"gender": "female", "skin": "ivory", "hair": "ponytail", "hair_color": "red", "beard": "none", "hat": "cap", "top": "tee", "color": "yellow", "pants": "overalls", "pants_color": "blue"},
	"Bec": {"gender": "female", "skin": "brown", "hair": "bun", "hair_color": "dark_brown", "beard": "none", "hat": "straw", "top": "singlet", "color": "green", "pants": "shorts", "pants_color": "khaki"},
	"Tom": {"gender": "male", "skin": "sand", "hair": "short", "hair_color": "blonde", "beard": "full", "hat": "beanie", "top": "work", "color": "orange", "pants": "cargo", "pants_color": "olive"},
}
# The host is the camera, and never seen. Its colour is one the mates don't wear.
const CAMERA := {"name": "Camera", "gender": "male", "color": "purple"}
# What the place is called, which its road sign shows. The day can't start until it has a name.
const PLACE := "Tallowwood"

# The trailer's own save folder and settings, so a run never touches the owner's.
const SAVES := "user://trailer/"
const SETTINGS := "user://trailer_view.cfg"
const UI_SIZE := "user://trailer_ui_size.cfg"
# How loud the game's own sounds are under the music, 0 to 1 as the Sounds slider has it. The same on every PC.
const GAME_SOUNDS := 0.5
# The till and the counter's bell ring over and over in a rush, and cut through the music, so they're this share as loud as in the game.
const RINGS := ["ca_ching", "bell"]
const RINGS_LOUD := 0.5
# How many of the game's frames go by before town or the mine is on screen.
const PLACE_FRAMES := 60
# Where the game is told the mouse is: nowhere near anything.
const OFF_WINDOW := Vector2(-100000.0, -100000.0)

var main: Main
# The game's music player, kept quiet: the trailer plays its own.
var music: Music
# The trailer's words, for a scene that shows its own (the end card). The runner sets it.
var words: CanvasLayer = null
# The camera's turn and zoom step, as last asked for.
var turn := 0
var zoom := 0

var _keeper: Node = null
var _folder := ""
# {name: {position, facing, held, work}}, sent every frame so they stay posed.
var _poses := {}


# Runs after everything else each frame, so what Main shows again is hidden before it's drawn. If the stage is let go of
# without being closed (a test that stops partway, say), it closes the game itself, so nothing is left behind.
class Keeper extends Node:
	var each_frame: Callable
	var main: Node
	var folder: String

	func _init(call_each_frame: Callable, its_main: Node, put_back: String) -> void:
		each_frame = call_each_frame
		main = its_main
		folder = put_back
		process_priority = 1000

	func _process(_delta: float) -> void:
		if each_frame.is_valid():
			each_frame.call()
			return
		Session.leave()
		Session.folder = folder
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		main.queue_free()
		queue_free()


# Hosts a game on land `number` under root, with the mates there and nothing but the picture showing. Opening again
# closes the last one first.
#
# A stop is one of the game's own part-grown ones (Presets.LIST), or "" for new land, as a new game gives it. A part-grown one
# comes with its buildings, its garden and its staff, and is never saved.
func open(root: Node, number: int, stop := "") -> void:
	close()
	_folder = Session.folder
	Session.folder = SAVES
	DirAccess.make_dir_recursive_absolute(SAVES)
	_clear_saves()
	main = load("res://view/main.tscn").instantiate()
	main.settings_path = SETTINGS
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.ui.settings_path = UI_SIZE
	root.add_child(main)
	main.around.arrives = false
	music = main.around._music
	# After the game's own, so what's in the way is empty again by the time the camera moves.
	Session.changed.connect(_on_changed)
	# Not open to anyone: nothing goes over the network.
	var save := Presets.save_of(stop, Session.player_hosting()) if stop != "" else _new_land(number)
	main.around.host({"name": CAMERA.name, "gender": CAMERA.gender, "color": CAMERA.color}, save, false)
	var world: Homestead = Session.world
	# Straight into the day, with no morning card.
	world.change({"do": "called", "name": PLACE})
	Session.ask("start_day")
	main._on_joined(Plot.START, Session.FACING_CAMERA)
	main.folks.shows_me = false
	for i in MATES.size():
		var name: String = MATES[i]
		world.arrive(name, Looks.clean(LOOKS[name].merged({"name": name})))
		mate(name, Plot.START_SPOTS[i + 1], Session.FACING_CAMERA, "", "")
	turn = Iso.turn
	zoom = main.screen._zoom
	weather("clear")
	_same_on_every_pc()
	_keeper = Keeper.new(_each_frame, main, _folder)
	root.add_child(_keeper)
	hide_ui()


# The same land each time, as a new game gives it: the tank, the run-down shack and the bush. As a save that Session.host opens, with
# nowhere to be written, and with the guide's first days behind it.
func _new_land(number: int) -> Dictionary:
	var land := Homestead.start(number, false, true, true, true)
	land.state.tutorial = {"step": Tutorial.STEPS.size(), "done": true, "ticks": [], "controls": true, "shack": true, "seeded": true}
	var out := land.saved()
	return out.merged({"format": Session.SAVE_FORMAT, "saved_at": Time.get_unix_time_from_system(), "tokens": {}, "places": {}, "path": ""})


# Gets the next frame right before Main has had a frame of its own, as happens on the frame a shot starts: what has changed
# in the world reaches the screen, and Main steps once by no time, which lifts the dark it starts under and puts the camera
# and the light where they should be.
func settle() -> void:
	if main == null:
		return
	Session.step(0.0)
	# The game makes a friend's body one shape a frame, so they'd pop in over the shot's first frames. Before the first
	# frame, everyone's are made at once, and they're dressed.
	var people: Dictionary = Session.state.get("people", {})
	for player: String in people:
		var look: Dictionary = people[player].look
		while not PersonLook.is_ready(look):
			PersonLook.make_one(look)
		main.folks.change(player)
	# And so does a traveller's, so anyone already out of their car is dressed at once, as behind the loading screen.
	var highway: Highway = main._highway
	for id: int in highway._waiting.keys():
		highway._dress(id, true)
	# The mates' places, now that the game knows they're here.
	for name in _poses:
		Session.player_moved.emit(name, _poses[name])
	let_camera_through()
	main._process(0.0)
	# Town and the mine take a moment to be drawn, which the game does behind the cab's black. Here it's before the first frame.
	if main.folks.place != Town.STOP:
		for i in PLACE_FRAMES:
			main._process(1.0 / 60.0)
	hide_ui()
	# Opening a game knocks like a button, and whatever the scene sold or put down as it was set up would sound all at once.
	var sounds: Sounds = main._sounds
	for voice: Variant in sounds._voices:
		if is_instance_valid(voice):
			voice.stop()
			voice.queue_free()
	sounds._voices.clear()


# Leaves the game and puts the save folder and the cursor back. Safe to call when nothing's open.
func close() -> void:
	if _keeper != null:
		_keeper.free()
		_keeper = null
	if main == null:
		return
	Session.changed.disconnect(_on_changed)
	Session.leave()
	# The houses' see-through walls are only put on screen by a frame of play (main.gd), so after a shot with none, they'd be left
	# behind when the game closes.
	var walls: Node3D = main._houses.seen_through
	if walls.get_parent() == null:
		walls.free()
	main.free()
	main = null
	music = null
	_poses.clear()
	_clear_saves()
	Session.folder = _folder
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# Nothing on screen but the picture: no hotbar, guide, tray, job sheet, music note, names or news, and no cursor. Main
# shows some of them again each frame, so this runs every frame too.
func hide_ui() -> void:
	for part in [main.hud, main.tray, main.job_sheet, main._guide, main.guide_card, main.guide_marks, main.guide_marks.pulses, main.guide_marks.patch(),
			main.orders_list, main.people_list, main.hold_ring, main._music_button, main._overlay, main._tiredness, main.around.news]:
		part.visible = false
	# The mouse is hidden, but the game still marks whatever's under where it was, and rings whoever's under it. It's kept
	# well off the window, and anything marked before that is hidden.
	main._pointer = OFF_WINDOW
	main.folks.shows_ring = false
	for part in [main.hands._mark, main.hands._far_mark, main.hands._box_mark, main.hands._edge, main.hands._ghost]:
		part.visible = false
	main.hands.note = ""
	if Input.mouse_mode != Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


# The game's music never plays, and never starts a song, while view/music.gd stays as it is: it stops hearing the game,
# its songs stop, and it stops stepping.
func quiet_music() -> void:
	for heard in [Session.joined, Session.changed]:
		for connection in heard.get_connections():
			if connection.callable.get_object() == music:
				heard.disconnect(connection.callable)
	for voice in music._voices:
		voice.player.stop()
		voice.player.queue_free()
	music._voices.clear()
	music.track = ""
	music.mood = ""
	music.process_mode = Node.PROCESS_MODE_DISABLED


# The camera looks at spot, from turn (0 to 7) and zoom step (of PixelScreen.zooms()), as a player's view would. The host's
# body isn't drawn, so moving it moves only the view. A new turn is a straight cut, never the game's own glide round.
func look(spot: Vector2, to_turn: int, to_zoom: int) -> void:
	main.folks.spot = spot
	turn = posmod(to_turn, Iso.TURNS)
	zoom = to_zoom
	if Iso.turn != turn:
		# The game keeps one turn for the mine and one for the stop, and shows the town from the other side of the stop's.
		main._mine_turn = turn
		main._wanted_turn = posmod(turn - (Main.TOWN_TURN if main.folks.place == Town.IN_TOWN else 0), Iso.TURNS)
		main._hiding.clear()
		main.screen.turn_to(turn)
	var steps := clampi(zoom, 0, main.screen.zooms().size() - 1)
	if main.screen._zoom != steps:
		main.screen.zoom(main.screen._zoom - steps)


# At the stop, nothing's in the camera's way: the game would push the host's body out of a wall, a bench or a tree, which shows as a
# jump. What's in the way is worked out again when something's built, so this is asked for after each step of a scene and each change
# the game makes. In town and the mine the camera has to stand clear.
func let_camera_through() -> void:
	main.folks._is_blocked_old = false
	main.folks._blocked = Obstacles.new()


func _on_changed(_change: Dictionary) -> void:
	if main.folks.place == Town.STOP:
		let_camera_through()


# A jump in the clock puts the light straight there, rather than sweeping round to it.
func hour(h: float) -> void:
	if absf(h - Session.state.hour) > 0.5:
		main._sky.clear()
	Session.state.hour = h


# The rest of today's weather: one of Weather.FORCED.
func weather(what: String) -> void:
	assert(Weather.FORCED.has(what), "no such weather: %s" % what)
	Session.state.forced_weather = {"what": what, "from": 0.0, "day": Session.state.day}


# Takes everyone, the camera too, to town or the mine. Spots there, for look and mate, are in the place's own cells. Call it
# before either.
func go(to: String) -> void:
	var world: Homestead = Session.world
	for name: String in [Session.me] + MATES:
		if to == Mine.IN_MINE:
			world.digging.send_in(name)
		else:
			world.taxi.send_in(name)
	# The game draws the place as it hears the camera's there.
	Session.step(0.0)


# Puts a mate there, facing that way, holding and doing that, and keeps them so until asked again.
func mate(name: String, spot: Vector2, facing: float, held: String, work: String) -> void:
	if not work in Messages.WORK:
		push_error("The trailer has %s at \"%s\", which players are never seen doing" % [name, work])
	spot = Places.to_sim(main.folks.place, spot)
	Session.world.stand(name, spot)
	_poses[name] = {"position": spot, "facing": facing, "held": held, "work": work}
	Session.player_moved.emit(name, _poses[name])


# A build, finished, as the kits put them. Gives its id. It asks the game's own rules first, so nothing's filmed that a player couldn't
# build: one that can't go there is an error, which stops the film.
func put(what: String, cell: Vector2i, build_turn := 0) -> int:
	var build := {"what": what, "cell": cell, "turn": build_turn, "left": 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	var why := Homestead.why_not_there(Session.state, build, [])
	if why != "":
		push_error("The trailer can't put a %s at %s: %s" % [what, cell, why])
	var id: int = Session.state.next_id
	Session.world.change({"do": "build", "id": id, "build": build})
	return id


# A floor, wall, window or door, built, at an edge (Edges).
func piece(what: String, at: Variant) -> void:
	Session.world.change({"do": "piece", "at": at, "piece": {"what": what, "drew": Session.me, "built": Session.me}})


func _each_frame() -> void:
	if main == null:
		return
	hide_ui()
	_soften_rings()
	for name in _poses:
		Session.player_moved.emit(name, _poses[name])


# This runs after the game's own frame, so one that has just started is turned down before any of it is heard.
func _soften_rings() -> void:
	var sounds: Sounds = main._sounds
	for voice: Variant in sounds._voices:
		if not is_instance_valid(voice) or voice.has_meta("softened"):
			continue
		voice.set_meta("softened", true)
		if RINGS.any(func(ring: String) -> bool: return voice.stream in sounds._streams[ring]):
			voice.volume_db += linear_to_db(RINGS_LOUD)


# The owner's own volumes and night brightness would change how the trailer looks and sounds. These are only set, never
# saved. Radios are muted: one a scene puts down must never play into the trailer's music.
func _same_on_every_pc() -> void:
	main._sounds.set_muted(false)
	main._sounds.set_volume(GAME_SOUNDS)
	main.around._radio.set_muted(true)
	main.around._night.set_muted(false)
	main.around._night.set_volume(Volume.DEFAULT_VOLUME)


# Once the trailer's done, with the game closed: takes away the trailer's own view and UI settings and its save folders from
# the user folder. Only those: a folder that still has anything else in it stays.
static func clean_up() -> void:
	for file in [SETTINGS, UI_SIZE]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	_clear_saves()
	# What the game keeps beside the saves of a game it hosts: this PC's player token and the door's key.
	for file in [Saves.TOKEN_FILE, Door.FILE]:
		if FileAccess.file_exists(SAVES + file):
			DirAccess.remove_absolute(SAVES + file)
	# The characters this PC made, and the copies kept beside it.
	for file in [Characters.FILE, Characters.FILE + Characters.OLD, Characters.FILE + Saves.NEW]:
		if FileAccess.file_exists(SAVES + file):
			DirAccess.remove_absolute(SAVES + file)
	# Deepest first. Removing a folder that isn't empty does nothing.
	for inside: String in [Session.EARLIER + Session.OLDER, Session.EARLIER, ""]:
		if DirAccess.dir_exists_absolute(SAVES + inside):
			DirAccess.remove_absolute(SAVES + inside)


# The trailer's own saves from before, so they don't pile up. Only ever in SAVES.
static func _clear_saves() -> void:
	for inside: String in ["", Session.EARLIER, Session.EARLIER + Session.OLDER]:
		var folder: String = SAVES + inside
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(Session.SAVE_END):
				DirAccess.remove_absolute(folder + file)
