extends Node

# Takes a picture of a moment, from inside the game, so it works with the screen asleep. It needs a window:
#   godot --path one-dusk -- --shot C:/somewhere/dusk.png --moment dusk
# Moments are noon, dusk, storm, night and carrying. Bots play up to a little before it at full
# speed, then 10 seconds go by for real. With --measure instead of --shot it prints how fast it runs.

const SECONDS := 10.0
const LOOK_SECONDS := 0.25
const MOST_LOOKS := 8000
const MEASURE_SECONDS := 10.0
const MOMENTS := {
	"noon": {"day": 1, "phase": "prep", "clock": 22.0, "stand": Vector2(11.5, 6.5), "facing": -PI / 2.0},
	"dusk": {"day": 3, "phase": "dusk", "clock": 70.0, "stand": Vector2(12.5, 12.5), "facing": PI / 2.0},
	"storm": {"day": 2, "phase": "dusk", "clock": 50.0, "stand": Vector2(11.5, 9.5), "facing": PI / 2.0},
	"night": {"day": 3, "phase": "dusk", "clock": 170.0, "stand": Vector2(12.5, 8.4), "facing": PI / 2.0},
	"carrying": {"day": 1, "phase": "dusk", "clock": 45.0, "stand": Vector2(12.5, 7.0), "facing": -PI / 4.0},
}
const GATHER := [Vector2(14.5, 6.5), Vector2(11.5, 3.0), Vector2(15.0, 8.5), Vector2(12.5, 9.0)]
const WISHES := [
	{"action": "pick", "bed": "creek"}, {"action": "take_plate"}, {"action": "take", "kind": "chicken"},
	{"action": "take", "kind": "cheese"}, {"action": "take", "kind": "tomato"}, {"action": "take", "kind": "bread"}, {"action": "take", "kind": "pickle"},
]

var _start: Node
var _main: Main
var _moment: Dictionary
var _name: String
var _my_bot := Bot.new()
var _seconds_left := SECONDS
var _has_played := false
var _frames: Array[float] = []


func _init(start: Node, main: Main) -> void:
	_start = start
	_main = main


func _ready() -> void:
	_name = _start.options.get("moment", "dusk")
	_moment = MOMENTS.get(_name, MOMENTS.dusk)
	if _start.options.has("measure"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.viewport_set_measure_render_time(_main.screen.world.get_viewport_rid(), true)
	Session.state_changed.connect(_play_my_part)


func _process(delta: float) -> void:
	if Session.world == null:
		return
	if not _has_played:
		_has_played = true
		_play_up_to_it(Session.world)
		if _name == "carrying":
			_fill_every_hand(Session.world)
		_main.crew.spot = _moment.stand
		_main.crew.facing = _moment.facing
		return
	_seconds_left -= delta
	if _start.options.has("measure"):
		_measure(delta)
	elif _seconds_left <= 0.0:
		_save()


# Straight to the world, because nobody is watching yet.
func _play_up_to_it(world: World) -> void:
	var brains := {Session.me: _my_bot}
	for bot in _start.bots:
		brains[bot.session.me] = bot.bot
	for look in MOST_LOOKS:
		var state := world.state
		if state.day > _moment.day or (state.day == _moment.day and state.phase == _moment.phase and state.clock >= _moment.clock):
			break
		var view := world.view_for_players()
		for player in brains:
			brains[player].act(view, player, view.players[player].badge, func(action, args): return world.request(player, action, args))
		world.tick(LOOK_SECONDS)


func _play_my_part(view: Dictionary) -> void:
	if _has_played and _name != "carrying" and view.players.has(Session.me):
		_my_bot.act(view, Session.me, view.players[Session.me].badge, func(action, args): _main.hands.requests.ask(action, args))


func _fill_every_hand(world: World) -> void:
	for bot in _start.bots:
		bot.is_resting = true
		bot.go_to(Rect2(GATHER[_start.bots.find(bot) % GATHER.size()], Vector2.ONE * 0.1), world.view_for_players())
	var wishes := WISHES.duplicate()
	for player in world.state.players:
		world.request(player, "put", {"spot": "shelf"})
		for wish in wishes.duplicate():
			if world.state.players[player].holding == null and _grant(world, player, wish):
				wishes.erase(wish)


func _grant(world: World, player: String, wish: Dictionary) -> bool:
	if wish.action == "pick":
		return world.request(player, "pick", {"bed": wish.bed}).ok
	if wish.action == "take_plate":
		return world.state.plates.keys().any(func(id): return world.request(player, "take_plate", {"plate": id}).ok)
	var right_kind: Array = world.state.crates.values().filter(func(crate): return crate.kind == wish.kind)
	return right_kind.any(func(crate): return world.request(player, "take", {"crate": crate.id}).ok)


func _save() -> void:
	set_process(false)
	await RenderingServer.frame_post_draw
	var error := get_window().get_texture().get_image().save_png(_start.options.shot)
	print("Saved %s" % _start.options.shot if error == OK else "Couldn't save the picture: %s" % error_string(error))
	get_tree().quit(0 if error == OK else 1)


func _measure(delta: float) -> void:
	if _seconds_left > 0.0:
		return
	_frames.append(delta)
	if _seconds_left > -MEASURE_SECONDS:
		return
	_frames.sort()
	var total: float = _frames.reduce(func(a, b): return a + b, 0.0)
	var world := _main.screen.world.get_viewport_rid()
	print("%s on %s at %s, world drawn at %s" % [_name, RenderingServer.get_video_adapter_name(), get_window().size, _main.screen.world.size])
	print("  %.0f frames a second on average, slowest 1%% %.1f ms" % [_frames.size() / total, _frames[int(_frames.size() * 0.99)] * 1000.0])
	print("  %d draw calls, %d triangles, graphics card %.2f ms, processor %.2f ms" % [
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.viewport_get_measured_render_time_gpu(world), RenderingServer.viewport_get_measured_render_time_cpu(world)])
	get_tree().quit()
