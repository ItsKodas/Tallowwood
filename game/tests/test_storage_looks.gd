extends RefCounted

# Every slot of storage has room to show its goods in the world.


func test_every_slot_has_somewhere_to_show(t):
	for what in Things.BUILDS:
		var build: Dictionary = Things.BUILDS[what]
		# Stockpiles show one heap for the lot.
		if not build.has("slots") or Things.is_stockpile(what):
			continue
		t.ok(BuildLook.spaces(what).size() >= build.slots, "%s has %d spaces for %d slots" % [what, BuildLook.spaces(what).size(), build.slots])


func test_a_full_fridge_shows_every_stack(t):
	var slots := Bag.empty(Things.BUILDS.fridge.slots)
	for i in slots.size():
		slots[i] = {"item": Dishes.COLD[i % Dishes.COLD.size()], "count": 5}
	t.ok(BuildLook.contents("fridge", slots).get_surface_count() > 0, "")
	var rooms := BuildLook.spaces("fridge")
	for i in rooms.size():
		for j in range(i + 1, rooms.size()):
			t.ok(not rooms[i].intersects(rooms[j]), "spaces %d and %d don't overlap" % [i, j])


func test_a_full_stack_of_each_dish_fits_on_its_shelf(t):
	var room: AABB = BuildLook.spaces("fridge")[6]
	for dish in Dishes.COLD:
		var blocks := Blocks.new()
		GoodsLook.pile(blocks, dish, Bag.stack_of(dish), room)
		t.ok(room.grow(0.02).encloses(blocks.mesh(Blocks.vivid()).get_aabb()), "%s inside %s" % [dish, room])
