class_name UiSize
extends Node

# How big words and panels are. Panels are laid out in units, and this says how many screen pixels each one gets, by
# telling the window to stretch more or less. Left alone, a 1440p screen gets the same pixels as a 1080p one. The size I
# pick is kept per PC, in steps from there, so it still fits on another screen.

signal changed

const SETTINGS_FILE := "user://ui_size.cfg"
const PART := "ui"
# What a 1080p screen has always had.
const NORMAL := 1.5
# Bigger screens get this share of what would fill as much of them, to the nearest half.
const SHARE := 0.8
const STEP := 0.25
const SMALLEST := 1.0
# Every panel has to fit in this many units.
const LEAST_ROOM := Vector2(1090.0, 617.0)

# Where every UiSize keeps the size, unless it's told otherwise. The tests point it at their own file, so a size picked
# while playing never reaches them.
static var kept_in := SETTINGS_FILE
# Where this one keeps the size.
var settings_path := kept_in
# How many steps bigger I like it, or smaller if it's below 0.
var steps := 0


func _ready() -> void:
	var file := ConfigFile.new()
	file.load(settings_path)
	var kept: Variant = file.get_value(PART, "steps", 0)
	steps = clampi(kept, -20, 20) if kept is int else 0
	get_window().size_changed.connect(_fit)
	_fit()


# Screen pixels to each unit, in a window this big.
static func pixels(window: Vector2, steps_bigger := 0) -> float:
	var normal := _normal(window)
	var most := maxf(minf(window.x / LEAST_ROOM.x, window.y / LEAST_ROOM.y), normal)
	return clampf(normal + steps_bigger * STEP, minf(SMALLEST, normal), most)


# Before any of my own steps.
static func _normal(window: Vector2) -> float:
	var full := _stretch(window)
	return minf(full, maxf(NORMAL, snappedf(full * SHARE, 0.5)))


# What the window does by itself.
static func _stretch(window: Vector2) -> float:
	return minf(window.x / 1280.0, window.y / 720.0)


func percent() -> int:
	var window := Vector2(get_window().size)
	return roundi(pixels(window, steps) / _normal(window) * 100.0)


func can_step(by: int) -> bool:
	var window := Vector2(get_window().size)
	return not is_equal_approx(pixels(window, _steps_here() + by), pixels(window, steps))


func step(by: int) -> void:
	if not can_step(by):
		return
	steps = _steps_here() + by
	var file := ConfigFile.new()
	file.set_value(PART, "steps", steps)
	file.save(settings_path)
	_fit()


# A smaller window may not fit as many as I picked, and then the next step is from what it does fit.
func _steps_here() -> int:
	var window := Vector2(get_window().size)
	var off := (pixels(window, steps) - _normal(window)) / STEP
	return clampi(steps, floori(off), ceili(off))


func _fit() -> void:
	var window := get_window()
	var wanted := pixels(window.size, steps) / _stretch(window.size)
	# Changing this says that the window's size changed, which comes back here.
	if not is_equal_approx(window.content_scale_factor, wanted):
		window.content_scale_factor = wanted
	changed.emit()
