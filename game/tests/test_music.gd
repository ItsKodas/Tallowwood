extends RefCounted

# Which song plays when.

const BOX := {"what": Tills.BOX, "cell": Vector2i(23, 1), "turn": 0, "left": 0, "coins": 0, "notes": [],
	"till": {"items": ["wood"], "every_dish": false, "everything": false, "is_open": true}}
# How long each new song is (seconds), from loops-2.txt.
const ENDS := {
	"first-light": 127.238, "sun-breaking-through": 90.206, "storms-rolling-in": 137.743, "wet-weather": 171.008,
	"light-rain": 122.618, "2am-truck-stop": 182.383, "golden-hour-peace": 184.538,
	"lazy-afternoon": 139.548, "sunny-dusty-roadside": 92.047,
	"crowded-truck-stop": 119.139, "trucks-pulling-in": 143.397, "headlights-at-dusk": 102.730, "busy-roadhouse-at-dusk": 126.685,
	"crystal-caverns": 90.081, "deep-sonar": 105.704, "outback-journey": 187.520,
}


const PINNED_DAY := ["day", "lazy-afternoon", "sunny-dusty-roadside"]
const PINNED_RAIN := ["wet-weather", "light-rain"]


# Nothing can play outside the game itself.
class Quiet extends Music:
	func _sound(song: String) -> void:
		pass


func land(hour: float, is_open: bool) -> Dictionary:
	var crate := {"what": "crate", "cell": Vector2i(22, 4), "turn": 0, "left": 0, "slots": [{"item": "wood", "count": 5}, null, null, null] if is_open else Bag.empty(4)}
	# The honesty box and the crate in one shop's zone, so the crate sells.
	var zone := {"name": "Shop 1", "cells": {Vector2i(23, 1): true, Vector2i(22, 4): true}, "by": "", "is_auto": true, "is_painted": false}
	return {"hour": hour, "builds": {1: BOX.duplicate(true), 2: crate}, "keeps": {}, "zones": {1: zone}}


func sky(what: String) -> Dictionary:
	return {"what": what, "strength": 0.5, "cloud": 0.5, "kind": "wet", "spell": 3}


func mood(hour: float, is_open: bool, what: String) -> String:
	return Music.mood_for(land(hour, is_open), sky(what))


func settle(music: Music, to: String, seconds: float) -> void:
	music.settle(to, Music.order(1, 2, to, 3 if to in Music.WEATHER_MOODS else -1), seconds)


func test_a_mood_for_each_part_of_the_day(t):
	for is_open in [true, false]:
		t.eq(mood(6.5, is_open, "clear"), "dawn", "")
		t.eq([8.0, 16.9].map(func(hour): return mood(hour, is_open, "clear")), ["day", "day"], "")
		t.eq([20.6, 25.0].map(func(hour): return mood(hour, is_open, "clear")), ["night", "night"], "")
	t.eq(mood(18.0, true, "clear"), "rush", "with something to sell")
	t.eq(mood(18.0, false, "clear"), "closed", "with nothing to sell")


func test_weather_comes_first(t):
	t.eq(mood(10.0, true, "light"), "rain", "")
	t.eq(mood(10.0, true, "heavy"), "storm", "")
	t.eq(mood(22.0, true, "storm"), "storm", "")
	t.eq(mood(15.0, true, "clearing"), "clearing", "")
	t.eq(mood(23.0, true, "light"), "rain", "")
	t.eq(mood(17.5, false, "clearing"), "closed", "the clearing is only before 5")


func test_the_rush_beats_all_but_a_storm(t):
	for what in ["light", "heavy", "clearing"]:
		t.eq(mood(18.0, true, what), "rush", what)
	t.eq(mood(18.0, true, "storm"), "storm", "")
	t.eq(mood(18.0, false, "light"), "rain", "nothing for sale")


func test_every_pc_picks_the_same_song(t):
	for mood_name in Music.MOODS:
		var one := Music.order(4, 9, mood_name, 2)
		t.eq(one, Music.order(4, 9, mood_name, 2), mood_name)
		var sorted := one.duplicate()
		sorted.sort()
		var all: Array = Music.MOODS[mood_name].duplicate()
		all.sort()
		t.eq(sorted, all, mood_name + " has each once")


# The order is worked out with plain sums, so it can't change with the engine. These are fixed.
func test_the_order_is_pinned(t):
	t.eq(Music.order(7, 3, "day", -1), PINNED_DAY, "day")
	t.eq(Music.order(7, 3, "rain", 2), PINNED_RAIN, "rain")


# The clock's songs keep their order all day, whatever the rain is doing. A weather mood's order goes with its spell.
func test_the_order_follows_the_spell_only_in_weather(t):
	# Not a day the wind blows hard, which has a song of its own first.
	var state := {"number": 7, "day": 4}
	for mood_name in Music.MOODS:
		if mood_name in Music.WEATHER_MOODS:
			continue
		var orders := []
		for spell in [-1, 0, 1, 2, 3]:
			orders.append(Music.order_for(state, {"spell": spell}, mood_name))
		for one in orders:
			t.eq(one, Music.order(7, 4, mood_name, -1), mood_name)
	for mood_name in Music.WEATHER_MOODS:
		for spell in [-1, 0, 1, 2, 3]:
			t.eq(Music.order_for(state, {"spell": spell}, mood_name), Music.order(7, 4, mood_name, spell), "%s in spell %d" % [mood_name, spell])
	# And it does change: some day, a later spell of rain starts on the other song.
	var differs := false
	for day in range(1, 30):
		var first := Music.order_for({"number": 7, "day": day}, {"spell": 0}, "rain")
		for spell in [1, 2, 3]:
			differs = differs or Music.order_for({"number": 7, "day": day}, {"spell": spell}, "rain") != first
	t.ok(differs, "some spell has its own order")


func test_moods_and_songs_agree(t):
	var heard := {}
	for mood_name in Music.MOODS:
		for song in Music.MOODS[mood_name]:
			t.ok(Music.SONGS.has(song), song)
			heard[song] = true
	for song in Music.SONGS:
		t.ok(heard.has(song), song + " is in a mood")


func test_never_twice_in_a_row(t):
	var music := Quiet.new()
	settle(music, "day", 1.0)
	for i in 6:
		var was := music.track
		music.step(Music.NEXT_SONG_SECONDS - 1.0)
		t.eq(music.track, was, "not yet")
		music.step(1.0)
		t.ok(music.track != was and music.track in Music.MOODS["day"] + [Music.JOURNEY], "after a while, another")
	var two := Quiet.new()
	settle(two, "rain", 1.0)
	var first := two.track
	two.step(Music.NEXT_SONG_SECONDS)
	t.ok(two.track != first, "")
	two.step(Music.NEXT_SONG_SECONDS)
	t.eq(two.track, first, "and back")
	var one := Quiet.new()
	settle(one, "clearing", 1.0)
	one.step(Music.NEXT_SONG_SECONDS * 2)
	t.eq(one.track, "sun-breaking-through", "only one to play")
	music.free()
	two.free()
	one.free()


func test_waits_before_weather_changes_the_song(t):
	var music := Quiet.new()
	music.play(Music.MENU)
	settle(music, "rain", 0.1)
	t.eq(music.mood, "rain", "from nothing, at once")
	t.ok(music.track in Music.MOODS["rain"], "")
	for i in 10:
		settle(music, "storm", 1.0)
	t.eq(music.mood, "rain", "ten seconds is not enough")
	settle(music, "rain", 1.0)
	for i in 14:
		settle(music, "storm", 1.0)
	t.eq(music.mood, "rain", "and it starts counting again")
	settle(music, "storm", 1.0)
	t.eq(music.mood, "storm", "after fifteen")
	t.ok(music.track in Music.MOODS["storm"], "")
	# The clock doesn't wait.
	var clock := Quiet.new()
	settle(clock, "day", 1.0)
	settle(clock, "night", 0.1)
	t.eq(clock.mood, "night", "day to night")
	t.ok(clock.track in Music.MOODS["night"], "")
	# The rush and the calm after it do.
	settle(clock, "rush", 1.0)
	t.eq(clock.mood, "rush", "night to rush")
	for i in 10:
		settle(clock, "closed", 1.0)
	t.eq(clock.mood, "rush", "sold out for a moment")
	settle(clock, "rush", 1.0)
	for i in 14:
		settle(clock, "closed", 1.0)
	t.eq(clock.mood, "rush", "counting again")
	settle(clock, "closed", 1.0)
	t.eq(clock.mood, "closed", "")
	for i in 14:
		settle(clock, "rush", 1.0)
	t.eq(clock.mood, "closed", "and back")
	settle(clock, "rush", 1.0)
	t.eq(clock.mood, "rush", "")
	# Joining or loading starts from the menu.
	var joined := Quiet.new()
	joined.play(Music.MENU)
	settle(joined, "storm", 0.0)
	t.eq(joined.mood, "storm", "a storm on joining")
	t.ok(joined.track in Music.MOODS["storm"], "")
	music.free()
	clock.free()
	joined.free()


func test_a_shared_song_carries_on(t):
	var music := Quiet.new()
	music.settle("rain", ["wet-weather", "light-rain"], 1.0)
	t.eq(music.track, "wet-weather", "")
	music.settle("storm", ["storms-rolling-in", "wet-weather"], Music.SETTLES)
	t.eq(music.mood, "storm", "")
	t.eq(music.track, "wet-weather", "the same song carries on")
	music.free()


func test_a_weather_song_plays_through_once(t):
	var music := Quiet.new()
	settle(music, "clearing", 1.0)
	for i in 20:
		settle(music, "day", 1.0)
	t.eq(music.track, "sun-breaking-through", "the song isn't cut off")
	t.eq(music.mood, "clearing", "")
	music.song_ended()
	t.eq(music.mood, "day", "when it ends, the day")
	t.ok(music.track in Music.MOODS["day"] + [Music.JOURNEY], "")
	# A storm doesn't wait for the end.
	var rain := Quiet.new()
	settle(rain, "rain", 1.0)
	for i in Music.SETTLES:
		settle(rain, "storm", 1.0)
	t.eq(rain.mood, "storm", "")
	# A song that ended earlier in the mood does count, once the change is wanted.
	var early := Quiet.new()
	settle(early, "rain", 1.0)
	early.song_ended()
	for i in 20:
		settle(early, "night", 1.0)
	t.eq(early.mood, "night", "it had ended")
	early.free()
	music.free()
	rain.free()


# The real player: a song that jumps back is one that ended.
func test_a_looping_song_is_noticed(t):
	var tree: SceneTree = Engine.get_main_loop()
	var music := Music.new()
	tree.root.add_child(music)
	await tree.process_frame
	settle(music, "rain", 1.0)
	var player: AudioStreamPlayer = music._current_player()
	t.ok(player != null, "playing")
	player.play(100.0)
	music.step(0.0)
	t.ok(not music._ended, "going on")
	player.play(10.0)
	music.step(0.0)
	t.ok(music._ended, "jumped back")
	music.free()


func test_every_song_is_there(t):
	for name in Music.SONGS:
		var stream: AudioStream = AudioFiles.open(Music.SONGS[name].file)
		t.ok(stream != null and stream.get_length() > Music.SONGS[name].get("loop_offset", 0.0) + 20.0, name)
		t.eq(Music.SONGS[name].seasons, [], name)
	for name in ENDS:
		var stream: AudioStream = AudioFiles.open(Music.SONGS[name].file)
		t.ok(absf(stream.get_length() - ENDS[name]) <= 0.05, "%s is %.3f s long" % [name, stream.get_length()])
