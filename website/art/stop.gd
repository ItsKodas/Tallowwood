extends SceneTree

# Pictures of the game being played, for the website and Steam: the trailer's own scenes (game/tools/trailer/) with nothing over them,
# one pixel for each pixel the game draws in a 1920 by 1080 window.
#
#   godot_console --path game --screen 1 --audio-driver Dummy -s ../website/art/stop.gd

const OUT := "res://../website/art/raw/"
const SMALL := Vector2i(640, 360)
# As in view/pixel_screen.gd. This script can't name any of the game's own, or they'd load before the game's ready for them.
const SHRINK := 3
const SPARE := 1
# These aren't in the trailer: the bush in winter with the wattles out, and the town at Christmas. See draw_year.
const YEAR := ["wattles", "christmas"]
const WALKS_FOR := 150
# The scene and how many seconds into it, which has to be before it ends, or the trailer quits there. Name scenes after "--" for only those.
const SHOTS := [["kitchen", 3.0], ["kitchen", 5.0], ["clearing", 2.0], ["clearing", 4.0], ["walls", 5.0], ["walls", 7.5], ["bakery", 2.5], ["garden", 2.5], ["stall", 2.0], ["town", 2.5], ["mine", 3.0], ["metal", 1.5], ["rush_kitchen", 4.0], ["rush_deck", 3.0], ["fire", 6.0]]


func _initialize() -> void:
	draw_all()


func draw_all() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = SMALL * SHRINK
	var only := OS.get_cmdline_user_args()
	for shot in SHOTS:
		if not only.is_empty() and not shot[0] in only:
			continue
		var film: Node = load("res://tools/trailer/trailer.tscn").instantiate()
		film.options = {"only": shot[0], "silent": true}
		film.set_process(false)
		root.add_child(film)
		film.set_process(false)
		var into := 0.0
		while into < shot[1]:
			film.advance(1.0 / 20.0)
			into += 1.0 / 20.0
			await process_frame
		await keep(film.stage, "stop_%s_%d.png" % [shot[0], int(shot[1])])
		film.stage.close()
		film.free()
	for scene in YEAR:
		if only.is_empty() or scene in only:
			await draw_year(scene)
	quit()


func keep(stage: RefCounted, called: String) -> void:
	await RenderingServer.frame_post_draw
	var picture: Image = stage.main.screen.world.get_texture().get_image()
	# Without the spare pixels it keeps round the edge for sliding.
	picture.get_region(Rect2i(Vector2i.ONE * SPARE, SMALL)).save_png(OUT + called)


# On the trailer's stage, on a day of the year it isn't filmed on, with the four of them walking along.
func draw_year(scene: String) -> void:
	var is_town := scene == "christmas"
	var stage: RefCounted = load("res://tools/trailer/stage.gd").new()
	var view: Script = load("res://view/view_settings.gd")
	var place: Script = load("res://tools/trailer/place.gd")
	view.save_turn(2 if is_town else 0, stage.SETTINGS)
	stage.open(root, 7, "cafe" if is_town else "")
	stage.quiet_music()
	var state: Dictionary = root.get_node("Session").state
	# Winter 18, and two nights before Christmas.
	state.day = 113 if is_town else 48
	state.seasons_from = 1
	stage.weather("clear")
	place.light(stage, 19.1 if is_town else 16.4)
	var at: Vector2 = load("res://rules/town.gd").BED + Vector2(-0.6, -6.2) if is_town else Vector2(45.0, 12.0)
	if is_town:
		stage.go("town")
	else:
		_grow(state, Vector2i(at))
		stage.main._turf.show_all()
		stage.main._wild.show_all(state.wild)
	stage.look(at, 2 if is_town else 0, 1)
	stage.settle()
	# Through the grass, or having a look at the tree.
	var from := {"Jo": Vector2(1.6, 0.9), "Sam": Vector2(2.7, 1.7), "Bec": Vector2(3.5, 0.6), "Tom": Vector2(4.6, 1.5)}
	var way := Vector2(-1.0, 0.25)
	var tree: Vector2 = load("res://rules/town.gd").BED
	var by_it := {"Jo": Vector2(2.4, -1.5), "Sam": Vector2(1.2, -2.3), "Bec": Vector2(3.0, -0.4), "Tom": Vector2(-0.2, -2.6)}
	for frame in WALKS_FOR:
		for name: String in from:
			if is_town:
				stage.mate(name, tree + by_it[name], (-by_it[name]).angle(), "", "")
			else:
				stage.mate(name, at + from[name] + way * (frame - WALKS_FOR * 0.45) / 60.0 * 1.6, way.angle(), "", "")
		if not is_town:
			stage.main._breeze.force = 0.75
		await process_frame
	await keep(stage, "stop_%s_0.png" % scene)
	stage.close()


# A paddock of long grass with wattles and gums about, and room for the four of them down the middle.
func _grow(state: Dictionary, at: Vector2i) -> void:
	for x in range(-18, 19):
		for y in range(-11, 12):
			var cell := at + Vector2i(x, y)
			var luck := absi(hash(cell)) % 100
			state.wild.erase(cell)
			if luck < 62:
				state.wild[cell] = "flowers" if luck < 7 else "weeds" if luck < 14 else "grass"
	for tree: Vector2i in [Vector2i(-7, -3), Vector2i(-3, -5), Vector2i(2, -4), Vector2i(6, -6), Vector2i(9, -2), Vector2i(-9, 4), Vector2i(-1, 7), Vector2i(5, 6)]:
		state.wild[at + tree] = "wattle"
	for tree: Vector2i in [Vector2i(-5, -7), Vector2i(0, -8), Vector2i(4, -9), Vector2i(-10, 0), Vector2i(8, 3), Vector2i(-5, 8), Vector2i(11, -6)]:
		state.wild[at + tree] = "gum"
