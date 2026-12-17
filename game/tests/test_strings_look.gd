extends "res://tests/helper.gd"

# Strings of lights as drawn, and what they hand to the night light.


func begin() -> StringsLook:
	start([SAM])
	clear_land()
	return StringsLook.new()


func post_at(spot: Vector2) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": Plot.anywhere(Strings.POST, spot, 0).merged({"left": 0, "by": SAM})})
	return id


func strung(from: Variant, to: Variant, what := "string_lights") -> int:
	var id: int = land.state.next_id
	land.change({"do": "string", "id": id, "string": {"what": what, "from": from, "to": to, "by": SAM}})
	return id


func test_look_follows_strings(t):
	var look := begin()
	var id := strung(post_at(Vector2(20.5, 6.5)), post_at(Vector2(24.5, 6.5)))
	look.show_all(land.state)
	t.eq(look.drawn().size(), 1, "")
	strung(post_at(Vector2(20.5, 8.5)), post_at(Vector2(22.5, 8.5)), "christmas_lights")
	look.change(land.state.next_id - 1)
	t.eq(look.drawn().size(), 2, "a new one")
	land.change({"do": "string", "id": id, "string": null})
	look.change(id)
	t.eq(look.drawn().size(), 1, "taken down")
	look.free()


func test_lit_strings_only_at_night(t):
	var look := begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	var id := strung(a, b)
	strung(b, post_at(Vector2(24.5, 8.5)), "christmas_lights")
	look.show_all(land.state)
	look.step(0.1, 0.0, 0.0)
	t.eq(look.lit_strings(), [], "by day")
	look.step(0.1, 1.0, 1.0)
	var lit := look.lit_strings()
	t.eq(lit.size(), 2, "")
	var one: Dictionary = lit.filter(func(each): return each.kind == 0)[0]
	var ends := Strings.ends_of(land.state, land.state.strings[id])
	t.ok(one.a.is_equal_approx(ends[0]) and one.b.is_equal_approx(ends[1]), "from hook to hook")
	t.eq([one.bulbs, snappedf(one.sag, 0.001), one.lit], [9, 0.2, 1.0], "")
	t.eq(lit.filter(func(each): return each.kind == 1).size(), 1, "Christmas lights are the other kind")
	t.ok(one.seed >= 0.0 and one.seed < 1.0, "")
	look.free()


func test_look_moves_with_its_post(t):
	var look := begin()
	var a := post_at(Vector2(20.5, 6.5))
	var b := post_at(Vector2(24.5, 6.5))
	strung(a, b)
	look.show_all(land.state)
	land.change({"do": "build", "id": b, "build": land.state.builds[b].merged(Plot.anywhere(Strings.POST, Vector2(25.5, 7.5), 0), true)})
	look.post_changed(b)
	look.step(0.1, 1.0, 1.0)
	t.ok(look.lit_strings()[0].b.is_equal_approx(Vector3(25.5, Strings.HOOK_HIGH, 7.5)), "followed: %s" % look.lit_strings()[0].b)
	look.free()


func test_look_skips_a_string_with_a_missing_hook(t):
	var look := begin()
	var a := post_at(Vector2(20.5, 6.5))
	land.state.strings[90] = {"what": "string_lights", "from": a, "to": 999, "by": SAM}
	land.state.strings[91] = {"what": "string_lights", "from": a, "to": Edges.between(Vector2i(25, 8), Vector2i(26, 8)), "by": SAM}
	look.show_all(land.state)
	look.step(0.1, 1.0, 1.0)
	t.eq([look.drawn().size(), look.lit_strings().size()], [0, 0], "")
	look.free()


func test_a_wall_taken_away_takes_its_string_off_screen(t):
	var look := begin()
	var edge := Edges.between(Vector2i(25, 6), Vector2i(26, 6))
	land.state.walls[edge] = {"what": "timber_wall", "drew": SAM, "built": SAM}
	var id := strung(post_at(Vector2(20.5, 6.5)), edge)
	look.show_all(land.state)
	t.eq(look.drawn().size(), 1, "")
	land.state.walls.erase(edge)
	look.walls_changed()
	t.eq(look.drawn().size(), 0, "string %d" % id)
	look.free()


# Each bulb has a soft glow round it in its own colour, only when the lamps are lit.
func test_each_bulb_glows_its_own_colour(t):
	var look := begin()
	var id := strung(post_at(Vector2(20.5, 6.5)), post_at(Vector2(24.5, 6.5)), "christmas_lights")
	look.show_all(land.state)
	var glows: MultiMeshInstance3D = look.glows_of(id)
	t.eq(glows.multimesh.instance_count, 9, "one per bulb")
	# A headless run's renderer keeps no instances, so the colours are checked where they come from.
	var first := StringsLook.bulb_color("christmas_lights", 0)
	var second := StringsLook.bulb_color("christmas_lights", 1)
	t.ok(first.r > first.g and second.g > second.r, "red, then green: %s %s" % [first, second])
	var warm := StringsLook.bulb_color("string_lights", 1)
	t.ok(warm.r > warm.b, "warm")
	look.step(0.1, 0.0, 0.0)
	t.eq(glows.visible, false, "not by day")
	look.step(0.1, 1.0, 1.0)
	t.eq(glows.visible, true, "")
	look.free()
