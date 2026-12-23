extends SceneTree

# Pictures of the game being played, for the website: the trailer's own scenes (game/tools/trailer/) with nothing over them,
# one pixel for each pixel the game draws in a 1920 by 1080 window.
#
#   godot_console --path game --screen 1 --audio-driver Dummy -s ../website/art/stop.gd

const OUT := "res://../website/art/raw/"
const SMALL := Vector2i(640, 360)
# As in view/pixel_screen.gd. This script can't name any of the game's own, or they'd load before the game's ready for them.
const SHRINK := 3
const SPARE := 1
# The scene and how many seconds into it.
const SHOTS := [["arrive", 3.0], ["clearing", 2.0], ["clearing", 5.0], ["stall", 8.0], ["first_dusk", 7.0], ["days", 12.0], ["days", 17.0], ["rush", 5.0], ["storm", 4.0]]


func _initialize() -> void:
	draw_all()


func draw_all() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = SMALL * SHRINK
	for shot in SHOTS:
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
		await RenderingServer.frame_post_draw
		var picture: Image = film.stage.main.screen.world.get_texture().get_image()
		# Without the spare pixels it keeps round the edge for sliding.
		picture.get_region(Rect2i(Vector2i.ONE * SPARE, SMALL)).save_png(OUT + "stop_%s_%d.png" % [shot[0], int(shot[1])])
		film.stage.close()
		film.free()
	quit()
