extends SceneTree

# Takes the game's title screen apart for the website: the sky, the mountains, the pines, the road, everyone who drives on it,
# the trains and the name, each as its own picture, pixel for pixel as the game draws them. The website puts them back
# together and moves them the way view/title/title_view.gd does. Run it again when the title screen changes, then art.py:
#
#   godot_console --path game --screen 1 --audio-driver Dummy -s ../website/art/title.gd
#
# It needs a real window, because nothing's drawn without one. The errors it prints as it starts are Godot loading this
# script before the game's own, and don't matter.

const OUT := "res://../website/art/raw/"
const HIGH := TitleView.ROAD_HIGH
# Whole pixels to a stretch of road, so its end meets its start. The title screen has 21.34 to a unit.
const EACH := 64.0 / 3.0
const STRETCH := TitleRoad.STRETCH * 2.0
const FRAMES := 4
# kind, id. The id picks the paint and the load, as it does in the game.
const VEHICLES := [["semi", 0], ["semi", 1], ["semi", 2], ["semi", 4], ["car", 0], ["car", 1], ["car", 2], ["car", 3], ["car", 8], ["car", 9],
		["ute", 0], ["ute", 1], ["ute", 4], ["ute", 5], ["caravan", 2], ["caravan", 1]]

var light := DayLight.at(TitleView.HOUR)


func _initialize() -> void:
	draw_all()


func draw_all() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	# The colors everything's finished in. The website finishes the road itself, because it's put together as it moves.
	Palette.kept_colors().get_image().save_png(OUT + "colors.png")
	await _sky("sky", Vector2i(2600, 330), 245.0)
	await _sky("sky_tall", Vector2i(1300, 700), 420.0)
	await _finished("peaks", Peaks.picture())
	await _finished("far_pines", Pines.picture(TitleView.STRIPS.far_pines.cells, 4, 8.0, 10.0, 0.2, 0.2, 0.15, 5))
	await _finished("pines", Pines.picture(TitleView.STRIPS.pines.cells, 3, 16.0, 17.0, 0.34, 0.0, 0.5, 9))
	Wordmark.picture("TALLOWWOOD", 3).save_png(OUT + "name.png")
	Wordmark.picture("TALLOW", 3).save_png(OUT + "name_top.png")
	Wordmark.picture("WOOD", 3).save_png(OUT + "name_bottom.png")
	await _road()
	for lane in TitleRoad.LANES.size():
		for one in VEHICLES:
			await _vehicle(one[0], one[1], lane)
	await _trains()
	print("done")
	quit()


func _picture(view: SubViewport) -> Image:
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := view.get_texture().get_image()
	out.convert(Image.FORMAT_RGBA8)
	return out


func _flat(size: Vector2i, material: ShaderMaterial, texture: Texture2D) -> Image:
	var view := SubViewport.new()
	view.transparent_bg = true
	view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var layer := TextureRect.new()
	layer.texture = texture if texture != null else PlaceholderTexture2D.new()
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.size = size
	material.set_shader_parameter("each", 1.0)
	material.set_shader_parameter("cells", Vector2(size))
	layer.material = material
	view.add_child(layer)
	root.add_child(view)
	var out := await _picture(view)
	view.free()
	return out


# ground is how far down the land starts.
func _sky(name: String, size: Vector2i, ground: float) -> void:
	var material := TitleView._material(load("res://view/title/title_sky.gdshader"))
	material.set_shader_parameter("high", light.sky)
	material.set_shader_parameter("low", light.horizon)
	material.set_shader_parameter("ground", ground)
	(await _flat(size, material, null)).save_png(OUT + name + ".png")


func _finished(name: String, picture: Image) -> void:
	var material := TitleView._material(load("res://view/title/title_layer.gdshader"))
	(await _flat(picture.get_size(), material, ImageTexture.create_from_image(picture))).save_png(OUT + name + ".png")


# The title road's own camera and light, over a picture this wide.
func _stage(wide: int) -> SubViewport:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.positional_shadow_atlas_size = 0
	view.size = Vector2i(wide, HIGH)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = HIGH / EACH
	camera.far = 60.0
	camera.basis = Basis.looking_at(Vector3(0.0, -sin(TitleRoad.TILT), cos(TitleRoad.TILT)))
	camera.position = TitleRoad.LOOKS_AT + camera.basis.z * TitleRoad.AWAY
	view.add_child(camera)
	TitleLight.add_to(view, light, Vector3(-0.75, 0.42, 0.5), Vector3(0.3, -0.5, 1.0), 2.1)
	root.add_child(view)
	return view


func _plane(material: Material) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(160.0, TitleRoad.GROUND.size.y)
	plane.material = material
	var out := MeshInstance3D.new()
	out.mesh = plane
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position.z = TitleRoad.GROUND.get_center().y
	return out


# The ground with everything on it, then what's in front of the trains, and what's in front of everyone, by themselves.
func _road() -> void:
	var road := TitleRoad.new(light)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = FileAccess.get_file_as_string("res://../website/art/title.gdshader")
	for part in ["tar", "paint", "gravel", "grass", "dry_grass", "sleeper", "rail", "track"]:
		material.set_shader_parameter(part, road._ground.get_shader_parameter(part))
	var parts := _roadside()
	var wires := Blocks.new()
	for high in [TitleRoad.WIRE, TitleRoad.WIRE + 0.2]:
		wires.box(Vector3(0.0, high, TitleTrains.TRACK), Vector3(160.0, 0.035, 0.035), TitleRoad.MAST)
	var wide := int(STRETCH * EACH)
	for layer in ["ground", "middle", "front"]:
		var view := _stage(wide)
		if layer == "ground":
			view.add_child(_plane(material))
			var wire := wires.node(Blocks.fine())
			wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			view.add_child(wire)
		for name in parts:
			if layer != "ground" and name != layer:
				continue
			for mesh in parts[name]:
				for i in range(-3, 3):
					var node := MeshInstance3D.new()
					node.mesh = mesh
					node.position.x = i * TitleRoad.STRETCH
					node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					view.add_child(node)
		(await _picture(view)).save_png(OUT + layer + ".png")
		view.free()
	road.free()


# As TitleRoad._add_roadside has it, with the same dice, but split by what stands in front of what.
func _roadside() -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = 1
	var front := Blocks.new()
	var middle := Blocks.new()
	for i in 190:
		TitleRoad._tuft(middle, Vector3(STRETCH / 2.0 * i / 190.0, 0.0, TitleRoad.GROUND.end.y - luck.randf_range(0.0, 0.5)), luck, 1.0)
	var behind := middle
	middle = Blocks.new()
	for i in 70:
		TitleRoad._tuft(middle, Vector3(luck.randf() * STRETCH / 2.0, 0.0, luck.randf_range(3.85, 4.25)), luck, 0.8)
	for i in 420:
		TitleRoad._tuft(middle, Vector3(STRETCH / 2.0 * i / 420.0, 0.0, luck.randf_range(4.15, 4.5)), luck, 1.05)
	for i in 60:
		TitleRoad._tuft(front, Vector3(luck.randf() * STRETCH / 2.0, 0.0, luck.randf_range(-3.2, -0.7)), luck, 0.7)
	var posts := {-0.45: Blocks.new(), 4.1: Blocks.new()}
	var masts := Blocks.new()
	for i in 4:
		for z: float in posts:
			var foot := Vector3(STRETCH / 2.0 * (i + 0.5) / 4.0, 0.0, z)
			posts[z].box(foot + Vector3.UP * 0.32, Vector3(0.1, 0.64, 0.1), Paint.POST)
			for x in [-0.06, 0.06]:
				posts[z].box(foot + Vector3(x, 0.52, 0.0), Vector3(0.04, 0.13, 0.09), Blocks.lamp(Color("d94a3d") if (x < 0.0) == (z < 0.0) else Color("fbf3e2")))
	for i in 3:
		var foot := Vector3(STRETCH / 2.0 * (i + 0.2) / 3.0, 0.0, TitleTrains.TRACK + 0.62)
		masts.box(foot + Vector3.UP * 1.1, Vector3(0.1, 2.2, 0.1), TitleRoad.MAST)
		for high in [TitleRoad.WIRE + 0.04, TitleRoad.WIRE + 0.24]:
			masts.box(foot + Vector3(0.0, high, -0.34), Vector3(0.06, 0.05, 0.66), TitleRoad.MAST)
	return {"behind": [behind.mesh(Blocks.bright()), masts.mesh()], "middle": [middle.mesh(Blocks.bright()), posts[4.1].mesh()],
			"front": [front.mesh(Blocks.bright()), posts[-0.45].mesh()]}


# Three things to a vehicle: itself, with its wheels in a few places, then a pale road with its shadow on it, with its
# headlights on as well, and with nothing on it.
func _vehicle(kind: String, id: int, lane: int) -> void:
	var name := "%s_%d_%s" % [kind, id, "near" if lane == TitleRoad.NEAR_LANE else "far"]
	var view := _stage(int((VehicleLook.LONG[kind] + 13.0) * EACH / 2.0) * 2)
	var look := VehicleLook.new({"id": id, "kind": kind, "col": false, "loose": false})
	look.show_loose(false)
	look.shine(0.0)
	look.position.z = TitleRoad.LANES[lane]
	look.scale.x = 1.0 if lane == TitleRoad.NEAR_LANE else -1.0
	view.add_child(look)
	look.set_process(false)
	var hub: String = look._hub if look._hub != "" else VehicleLook.HUBS[(id * 7 + look._kind_number()) % VehicleLook.HUBS.size()]
	var spokes: int = {"chrome": 5, "steel": 4, "alloy": 5, "all_terrain": 6}[hub]
	for frame in FRAMES:
		for wheel in look._turning:
			wheel.rotation.z = -TAU / spokes * frame / FRAMES
		(await _picture(view)).save_png(OUT + "%s_%d.png" % [name, frame])
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color("55505c")
	pale.roughness = 1.0
	pale.metallic_specular = 0.0
	view.add_child(_plane(pale))
	(await _picture(view)).save_png(OUT + name + "_shade.png")
	look.shine(light.lamps)
	(await _picture(view)).save_png(OUT + name + "_shine.png")
	look.visible = false
	(await _picture(view)).save_png(OUT + name + "_bare.png")
	view.free()


func _trains() -> void:
	for kind in [TitleTrains.COMMUTER, TitleTrains.FREIGHT]:
		var trains := TitleTrains.new()
		var long := TitleTrains.length(kind)
		var view := _stage(int((long + 1.0) * EACH / 2.0) * 2)
		view.add_child(trains)
		trains._trains[kind].visible = true
		trains._trains[kind].position.x = long / 2.0
		(await _picture(view)).save_png(OUT + "train_%s.png" % kind)
		view.free()
