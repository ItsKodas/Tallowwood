class_name CookTrial
extends Control

# A trial of trade levels, for the owner only: each chop at the prep table is rated by how close it lands to its mark, and
# gives make-believe Cook XP that fills this bar. The XP is never saved or sent to the host, and lasts until the game closes,
# so it outlives the strip, which is made again each time it opens. It's on in copies run from the project folder and off
# in exported builds. See docs/superpowers/specs/2026-12-18-cut-quality-design.md. To take it out, delete this file and
# test_cut_quality.gd, and in the rest look for "cook trial": the marks, spans, cut spots and rating in PrepSteps, the big
# foods, ticks, gaps and pop-ups in PrepBoard, the bar in PrepStrip, and its tests at the end of test_prep_strip.gd.

const XP := {"spot_on": 10, "near_enough": 7, "bit_off": 4}
const WORDS := {"spot_on": "Spot on", "near_enough": "Near enough", "bit_off": "Bit off"}
# Level 2 takes this much, and each level after takes MORE than the last.
const FIRST := 50
const MORE := 25
# How long a level-up shows.
const SHOUT := 1.0
const WIDE := 270.0
const SIZE := Brush.WORDS - 2
const PAPER := Color("f7ead7")
const PENCIL := Color("5c3524")

static var xp := 0
# -1 follows the build; 0 is off and 1 is on, for tests.
static var forced := -1

var _shout := 0.0


static func is_on() -> bool:
	if forced >= 0:
		return forced == 1
	return on_for(OS.has_feature("template"))


# On when run from the project folder, off in any exported build, debug or not.
static func on_for(is_exported: bool) -> bool:
	return not is_exported


static func level_at(total: int) -> int:
	var level := 1
	var need := FIRST
	while total >= need:
		total -= need
		level += 1
		need += MORE
	return level


static func level() -> int:
	return level_at(xp)


# How far into this level, and how much it takes.
static func into_level() -> int:
	var total := xp
	var need := FIRST
	while total >= need:
		total -= need
		need += MORE
	return total


static func needed() -> int:
	return FIRST + MORE * (level() - 1)


# Adds what a rating word is worth. True when it takes the level up.
static func add(word: String) -> bool:
	if not XP.has(word):
		return false
	var was := level()
	xp += XP[word]
	return level() > was


static func reset() -> void:
	xp = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, Brush.capital(SIZE) + 6.0)


# A level-up: the new level and a word of praise, for a moment.
func shout() -> void:
	_shout = SHOUT
	queue_redraw()


func _process(delta: float) -> void:
	if _shout > 0.0:
		_shout = maxf(_shout - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	var base := size.y - 3.0
	if _shout > 0.0:
		Brush.write(self, "Cook %d  Getting the hang of it" % level(), Vector2(0.0, base), PlainLook.HIGHLIGHT, SIZE)
		return
	var name := "Cook %d" % level()
	Brush.write(self, name, Vector2(0.0, base), Chunky.FAINT, SIZE)
	var trial_wide := Brush.words_size("trial", -1.0, SIZE - 2).x
	var from := Brush.words_size(name, -1.0, SIZE).x + 8.0
	var to := size.x - trial_wide - 8.0
	# A pencilled box on paper, filled as far as this level's gone.
	var high := roundf(Brush.capital(SIZE))
	var box := Rect2(Vector2(roundf(from), roundf(base - high)), Vector2(roundf(maxf(to - from, 10.0)), high))
	draw_rect(box, PAPER)
	var full := float(into_level()) / float(needed())
	draw_rect(Rect2(box.position, Vector2(roundf(box.size.x * full), box.size.y)), PlainLook.HIGHLIGHT)
	draw_rect(box, PENCIL, false, 2.0)
	Brush.write(self, "trial", Vector2(size.x - trial_wide, base), Chunky.FAINT * Color(1.0, 1.0, 1.0, 0.7), SIZE - 2)
