extends "res://tests/helper.gd"

# The weather, worked out from the save's number and the day.

# Every kind of day, over many saves. Gives {kind: [[number, day, day_of]]}.
func sample(numbers: int, first_day: int, days: int) -> Dictionary:
	var out := {"clear": [], "showers": [], "wet": [], "storm": []}
	for n in range(1, numbers + 1):
		for d in range(first_day, first_day + days):
			var w := Weather.day_of(n, d)
			out[w.kind].append([n, d, w])
	return out


func test_the_same_day_is_always_the_same(t) -> void:
	Weather.clear_cache()
	var before: Dictionary = Weather.day_of(7, 12).duplicate(true)
	Weather.clear_cache()
	seed(1)
	randi()
	t.eq(Weather.day_of(7, 12), before)
	t.eq(Weather.day_of(7, 12).kind, before.kind)


# Spells as from, to, heavy; checked to a thousandth of an hour.
func recipe_is(t, number: int, day: int, kind: String, spells: Array) -> void:
	var w := Weather.day_of(number, day)
	t.eq(w.kind, kind)
	t.eq(w.spells.size(), spells.size())
	for i in mini(w.spells.size(), spells.size()):
		t.near(w.spells[i].from, spells[i][0])
		t.near(w.spells[i].to, spells[i][1])
		t.eq(w.spells[i].heavy, spells[i][2])


func test_the_recipe_never_drifts(t) -> void:
	# Change RECIPE and these together, or old saves and new ones get different weather.
	t.eq(Weather.RECIPE, 1)
	recipe_is(t, 1, 22, "showers", [[9.588792, 12.496076, false], [17.365635, 20.308326, false]])
	recipe_is(t, 1, 10, "showers", [[15.260005, 18.293262, false]])
	recipe_is(t, 1, 11, "wet", [[6.0, 9.294544, false], [9.294544, 12.717907, true], [12.717907, 16.415702, false], [16.415702, 18.527601, true], [18.527601, 20.527601, false]])
	recipe_is(t, 1, 14, "storm", [[14.219945, 16.268458, true]])


func test_how_often(t) -> void:
	var s := sample(200, 3, 100)
	for kind in Weather.KINDS:
		var share: float = s[kind].size() / 20000.0 * 100.0
		t.ok(absf(share - Weather.KINDS[kind]) <= 2.0, "%s was %.1f%%" % [kind, share])


func test_first_two_days_are_clear(t) -> void:
	for n in range(1, 501):
		for d in [1, 2]:
			var w := Weather.day_of(n, d)
			t.eq(w.kind, "clear")
			t.eq(w.spells.size(), 0)


func test_spells_are_long_enough(t) -> void:
	var s := sample(300, 3, 30)
	t.ok(s.showers.size() > 100 and s.wet.size() > 50 and s.storm.size() > 50)
	for e in s.showers:
		var sp: Array = e[2].spells
		t.ok(sp.size() == 1 or sp.size() == 2, "showers have one or two spells")
		for i in sp.size():
			var length: float = sp[i].to - sp[i].from
			t.ok(length >= 2.0 - 0.0001 and length <= 4.0 + 0.0001, "shower of %.2f hours" % length)
			t.ok(not sp[i].heavy)
			t.ok(sp[i].from >= 6.0 and sp[i].to <= 27.0 + 0.0001)
			if i > 0:
				t.ok(sp[i].from - sp[i - 1].to >= Weather.SHORTEST - 0.0001, "gap of %.2f" % (sp[i].from - sp[i - 1].to))
	for e in s.wet:
		var sp: Array = e[2].spells
		t.near(sp[0].from, 6.0)
		t.ok(sp[sp.size() - 1].to >= 18.0 - 0.0001 and sp[sp.size() - 1].to <= 22.0 + 0.0001)
		for i in sp.size():
			var stretch: float = sp[i].to - sp[i].from
			t.ok(stretch >= 2.0 - 0.0001 and stretch <= 4.0 + 0.0001, "stretch of %.2f" % stretch)
			if i > 0:
				t.near(sp[i].from, sp[i - 1].to)
				t.ok(sp[i].heavy != sp[i - 1].heavy, "wet stretches alternate")
	for e in s.storm:
		var sp: Array = e[2].spells
		t.eq(sp.size(), 1)
		t.ok(sp[0].heavy)
		t.ok(sp[0].from >= 14.0 - 0.0001 and sp[0].from <= 15.0 + 0.0001)
		t.ok(sp[0].to <= 17.0 + 0.0001 and sp[0].to - sp[0].from >= 2.0 - 0.0001)


func test_hours_past_midnight_are_the_same_day(t) -> void:
	var found := false
	for n in range(1, 2000):
		var w := Weather.day_of(n, 5)
		if w.kind != "showers" or w.spells[w.spells.size() - 1].to <= 25.5:
			continue
		var last: Dictionary = w.spells[w.spells.size() - 1]
		if last.from > 25.0:
			continue
		found = true
		var at := Weather.at(n, 5, 25.5)
		t.eq(at.what, "light")
		t.eq(at.spell, w.spells.size() - 1)
		t.ok(at.strength > 0.0)
		t.eq(Weather.at(n, 6, 1.5).what, "clear")
		break
	t.ok(found, "a shower running past midnight")


func test_clearing(t) -> void:
	var storm := false
	var late := false
	var gap := false
	var s := sample(400, 3, 10)
	for e in s.storm:
		var n: int = e[0]
		var d: int = e[1]
		var sp: Array = e[2].spells
		var to: float = sp[0].to
		if not storm:
			storm = true
			t.eq(Weather.at(n, d, to - 0.1).what, "storm")
			t.eq(Weather.at(n, d, to + 0.1).what, "clearing")
			t.eq(Weather.at(n, d, to + 0.1).spell, 0)
			t.eq(Weather.at(n, d, to + 1.9).what, "clearing")
			t.eq(Weather.at(n, d, to + 2.1).what, "clear")
			t.eq(Weather.at(n, d, to + 2.1).spell, -1)
			t.near(Weather.at(n, d, to).cloud, 0.5)
			t.near(Weather.at(n, d, to + Weather.CLEARING_HOURS).cloud, 0.0)
	for e in s.showers:
		var n: int = e[0]
		var d: int = e[1]
		var sp: Array = e[2].spells
		var last: Dictionary = sp[sp.size() - 1]
		if last.to > Weather.CLEARING_BY and not late:
			late = true
			t.eq(Weather.at(n, d, last.to + 0.1).what, "clear")
			t.near(Weather.at(n, d, last.to).cloud, 0.0)
		if sp.size() == 2 and not gap:
			gap = true
			t.eq(Weather.at(n, d, (sp[0].to + sp[1].from) / 2.0).what, "clear")
		if last.to <= Weather.CLEARING_BY:
			var before: float = Weather.at(n, d, last.to - 0.01).cloud
			var after: float = Weather.at(n, d, last.to + 0.01).cloud
			t.ok(absf(before - after) < 0.05, "cloud jumped %.3f" % absf(before - after))
	t.ok(storm and late and gap)


func test_rain_and_cloud_fade(t) -> void:
	var s := sample(300, 3, 10)
	var e: Array = s.showers[0]
	var sp: Array = e[2].spells
	t.near(Weather.at(e[0], e[1], sp[0].from).strength, 0.0)
	t.near(Weather.at(e[0], e[1], sp[0].from + Weather.EDGE).strength, 1.0)
	t.near(Weather.at(e[0], e[1], sp[0].to).strength, 0.0)
	var w: Array = s.wet[0]
	var ws: Array = w[2].spells
	t.ok(ws.size() > 1, "a wet day has touching stretches")
	for i in range(1, ws.size()):
		t.near(Weather.at(w[0], w[1], ws[i].from).strength, 1.0, "between touching stretches")
		t.near(Weather.at(w[0], w[1], ws[i].from).cloud, 1.0)
	t.near(Weather.at(w[0], w[1], ws[0].from).strength, 0.0)
	var st: Array = s.storm[0]
	var start: float = st[2].spells[0].from
	t.near(Weather.at(st[0], st[1], 12.9).cloud, 0.0)
	t.near(Weather.at(st[0], st[1], start).cloud, 1.0)
	t.ok(Weather.at(st[0], st[1], (13.0 + start) / 2.0).cloud > 0.3)
