extends "res://tests/helper.gd"

# What's heard when. What it sounds like is up to people.


func test_every_take_is_there(t):
	for name in Sounds.TAKES:
		for i in Sounds.TAKES[name]:
			t.ok(ResourceLoader.exists("res://sounds/%s-%d.ogg" % [name, i + 1]), name)
		t.ok(not ResourceLoader.exists("res://sounds/%s-%d.ogg" % [name, Sounds.TAKES[name] + 1]), "no more of " + name)
	for name in Sounds.LOOPS:
		t.ok(ResourceLoader.exists("res://sounds/%s.ogg" % name), name)


func test_everything_i_can_hit_or_make_has_a_sound(t):
	for what in Things.WILD:
		for is_last in [true, false]:
			t.ok(Sounds.TAKES.has(LandSounds.hit(what, is_last)), what)
	for item in Things.RECIPES:
		t.ok(LandSounds.MAKING.has(item) and Sounds.TAKES.has(LandSounds.MAKING[item][0]), item)
	for item in Things.STORABLE:
		t.ok(Sounds.TAKES.has(LandSounds.put(item)), item)
	for what in Things.BUILDS:
		t.ok(Things.BUILDS[what].in != "Ground" or Things.is_loose(what) or LandSounds.ON_PATHS.has(what), what)


func test_water_is_heard(t):
	t.ok(LandSounds.SPLASH in Sounds.LOOPS, "a sound that's there")
	var state := {"builds": {7: {"what": "tank", "cell": Vector2i(10, 10), "turn": 0, "left": 0}}}
	var one := LandSounds.splash_of(state, {"do": "tended", "by": SAM, "cell": Vector2i(3, 4), "does": "water", "what": "radishes", "gives": {}})
	t.eq(one, {"at": Vector2(3.5, 4.5), "seconds": LandSounds.SPLASH_SECONDS}, "a tile watered")
	t.eq(LandSounds.splash_of(state, {"do": "tended", "by": SAM, "cell": Vector2i(3, 4), "does": "plant", "what": "radishes", "gives": {}}), {}, "not planting")
	var row := LandSounds.splash_of(state, {"do": "watered", "by": SAM, "cells": [Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 4)]})
	t.eq(row.at, Vector2(4.5, 4.5), "the middle of a row")
	t.ok(row.seconds > one.seconds, "and longer")
	t.eq(LandSounds.splash_of(state, {"do": "poured", "by": SAM, "id": 7}), {"at": Vector2(11.0, 11.0), "seconds": LandSounds.SPLASH_SECONDS}, "at a tank")
	t.eq(LandSounds.splash_of(state, {"do": "poured", "by": SAM, "id": 8}), {}, "not one that's gone")


func test_further_is_quieter(t):
	var loud := [0.0, 3.0, 7.0, 15.0, 30.0, 34.0, 100.0].map(Sounds.fades)
	for i in loud.size() - 1:
		t.ok(loud[i] >= loud[i + 1], str(loud))
	t.eq([loud[0], loud[2], loud[-1]], [1.0, 0.5, 0.0], "")


func test_the_bush_by_the_hour(t):
	t.eq([LandSounds.bush_at(12.0).crickets, LandSounds.bush_at(12.0).cicadas], [0.0, 2.0], "")
	t.eq([LandSounds.bush_at(22.0).crickets, LandSounds.bush_at(22.0).cicadas], [2.0, 0.0], "")
	t.eq(LandSounds.bush_at(2.0).crickets, 2.0, "after midnight too")
	t.eq([23.0, 2.0, 12.0].map(func(hour): return LandSounds.is_between(hour, 20.0, 4.5)), [true, true, false], "")


func test_underfoot(t):
	start([SAM])
	clear_land()
	var at := Vector2(23.5, 5.5)
	t.eq(LandSounds.underfoot(land.state, at), "step_grass", "")
	land.change({"do": "build", "id": 50, "build": {"what": "gravel_path", "cell": Vector2i(23, 5), "turn": 0, "left": 0}})
	t.eq(LandSounds.underfoot(land.state, at), "step_gravel", "")
	land.change({"do": "piece", "at": Edges.of_cell(Vector2i(23, 5)), "piece": {"what": "timber_floor", "drew": SAM, "built": SAM}})
	t.eq(LandSounds.underfoot(land.state, at), "step_boards", "")


func test_the_top_of_the_slider_is_only_a_bit_more(t):
	var sounds := Sounds.new()
	var heard := []
	for at in [0.0, 0.25, 0.5, 1.0]:
		sounds.volume = at
		heard.append(sounds.bus_gain())
	t.eq(heard, [0.0, 0.25, 1.0, Sounds.MOST_GAIN], "")
	sounds.muted = true
	t.eq(sounds.bus_gain(), 0.0, "muted")
	sounds.free()


# Hanging a string of lights sounds from its middle, for everyone near.
func test_hanging_is_heard(t):
	var state := {"builds": {1: Plot.anywhere(Strings.POST, Vector2(20.5, 6.5), 0).merged({"left": 0}), 2: Plot.anywhere(Strings.POST, Vector2(24.5, 6.5), 0).merged({"left": 0})}, "walls": {}, "strings": {5: {"what": "string_lights", "from": 1, "to": 2, "by": "Sam"}}}
	t.eq(LandSounds.hung_at(state, {"do": "hung", "by": "Sam", "id": 5}), Vector2(22.5, 6.5), "")
	t.eq(LandSounds.hung_at(state, {"do": "hung", "by": "Sam", "id": 6}), null, "not one that's gone")
	t.ok(Sounds.TAKES.has(LandSounds.HUNG), "a sound that's there")


func test_a_sale_with_nothing_paid_makes_no_ca_ching(t):
	t.eq([LandSounds.rings_up({"do": "sale", "paid": 4}), LandSounds.rings_up({"do": "sale", "paid": 0})], [true, false], "")


# Remembers what it was asked to play instead of playing it.
class Spy:
	extends Sounds
	var played := []
	var pitches := []

	func play_at(name: String, at: Vector2, loud := 1.0, high := 1.0, least := 0.0) -> void:
		played.append([name, at])
		pitches.append(high)


# A car tooting is news for every PC, like the bell: it alters nothing.
func test_a_toot_is_heard_and_changes_nothing(t):
	start()
	var before := land.state.duplicate(true)
	land.change({"do": "toot", "id": 7, "at": Vector2(22.5, -3.0), "kind": "truck"})
	t.eq(land.state, before, "nothing changed")
	var spy := Spy.new()
	var houses := Houses.new()
	var builds := Builds.new()
	var folks := Folks.new()
	var highway := Highway.new()
	var heard := LandSounds.new(spy, folks, highway, houses, builds)
	heard.hear({"do": "toot", "id": 7, "at": Vector2(22.5, -3.0), "kind": "car"})
	heard.hear({"do": "toot", "id": 8, "at": Vector2(22.5, -3.0), "kind": "truck"})
	heard.hear({"do": "toot", "id": 9, "at": Vector2(22.5, -3.0)})
	t.eq(spy.played.size(), 3, "each toot, where it was")
	t.eq(spy.played[0], ["toot", Vector2(22.5, -3.0)], "the toot, where it was")
	t.eq(spy.pitches, [1.0, 0.72, 1.0], "a truck's is deeper; no kind is a car's")
	for one in [spy, houses, builds, folks, highway]:
		one.free()
