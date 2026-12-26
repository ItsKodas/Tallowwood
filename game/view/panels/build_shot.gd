class_name BuildShot
extends SubViewport

# A little picture of something to build, seen the way it'll stand on the land, or of a stack of something that's made.

const CELLS := Vector2i(46, 34)

static var kept := {}


# Made once and kept by whoever asked first, so it needs somewhere in the tree to be drawn.
static func of(what: String, holder: Node) -> Texture2D:
	if not kept.has(what) or not is_instance_valid(kept[what]):
		kept[what] = BuildShot.new(what)
		holder.add_child(kept[what])
	return kept[what].get_texture()


func _init(what: String) -> void:
	own_world_3d = true
	transparent_bg = true
	size = CELLS
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var shape := MeshInstance3D.new()
	var tank := Water.size_opened_by(what)
	shape.mesh = BuildLook.mesh(Water.TANK, tank) if tank >= 0 else PieceLook.whole(what) if Things.PIECES.has(what) else _stack(what) if not Things.BUILDS.has(what) else BuildLook.mesh(what, 5 if what in BuildLook.JOINED else 0)
	shape.material_override = Blocks.person()
	var box := shape.mesh.get_aabb()
	# A build with no look of its own yet is a cell's worth of nothing, so the camera still has something to frame.
	if box.size == Vector3.ZERO:
		box = AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE)
	if Things.BUILDS.has(what) and Things.piled_in(what) != "":
		# They mostly differ by what's on them.
		var heap := MeshInstance3D.new()
		heap.mesh = BuildLook.heap(Things.piled_in(what), GoodsLook.HEAP)
		heap.material_override = Blocks.person()
		add_child(heap)
		box = box.merge(heap.mesh.get_aabb())
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	# Always as it stands in the playing view, even if it's first drawn while looking down from above.
	camera.basis = Iso.camera_basis_at(0, Iso.SLOPE, 0.0)
	# As big as fits, whatever its shape.
	var seen := Transform3D(camera.basis.inverse(), Vector3.ZERO) * box
	camera.size = maxf(seen.size.y, seen.size.x * CELLS.y / CELLS.x) * 1.12
	camera.position = box.get_center() + camera.basis.z * 20.0
	for part in [shape, camera]:
		add_child(part)
	Stage.light_figure(self)
	# The first draw can come out blank, for walls and floors above all, so it's drawn once more.
	RenderingServer.frame_post_draw.connect(func(): render_target_update_mode = SubViewport.UPDATE_ONCE, CONNECT_ONE_SHOT)


# Research opens a few things that aren't builds, such as copper sheets: a full stack of them.
static func _stack(item: String) -> Mesh:
	var blocks := Blocks.new()
	GoodsLook.pile(blocks, item, Bag.stack_of(item), AABB(Vector3(-0.5, 0.0, -0.4), Vector3(1.0, 0.8, 0.8)))
	return blocks.mesh()
