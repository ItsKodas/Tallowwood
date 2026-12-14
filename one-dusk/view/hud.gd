class_name Hud
extends Control

# The corner notes: the day and time, money, tonight's board, one goal, and what I'm carrying.

const MARGIN := 8.0
const GAP := 6
const GOAL_WIDTH := 520.0
const WHO_COLOR := Color("8f2a36")
const PHASES := {"prep": "getting ready", "practice": "practice", "dusk": "dusk"}
const CLOCK_STEP_MINUTES := 10

var _when := PlainLook.label("")
var _money := PlainLook.label("")
var _board := PlainLook.label("")
var _who := PlainLook.label("", PlainLook.SMALL, WHO_COLOR)
var _goal := PlainLook.paragraph("", PlainLook.NORMAL, Overlay.INK)
var _holding := PlainLook.label("")
var _holding_note: PanelContainer
var _notes: VBoxContainer


func _init() -> void:
	_goal.custom_minimum_size.x = GOAL_WIDTH
	_holding_note = _note(_holding, Overlay.INK, Overlay.PAPER)
	var top := PlainLook.row([_when, _money, _board].map(_note.bind(Overlay.INK, Overlay.PAPER)), GAP)
	_notes = PlainLook.stack([top, _note(PlainLook.stack([_who, _goal], 0), Overlay.PAPER, Overlay.INK), _holding_note], GAP)
	_notes.position = Vector2.ONE * MARGIN
	add_child(_notes)
	for part in [self, _notes] + _notes.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


# mine is what only this PC knows. See Hands.mine().
func show_view(view: Dictionary, me: String, mine := {}) -> void:
	visible = view.players.has(me)
	if not visible:
		return
	_when.text = when(view)
	_money.text = "$%d" % view.money
	_board.text = "Tonight: %s" % " and ".join(view.board)
	var goal := Goals.goal(view, me, mine)
	_who.text = goal.who
	_goal.text = goal.text
	var holding := FoodWords.holding(view, me)
	_holding.text = "Holding: %s" % holding
	_holding_note.visible = holding != ""


func clear() -> void:
	hide()


# Where the notes are, so signs can keep clear of them.
func covers() -> Rect2:
	return Rect2(_notes.global_position, _notes.get_combined_minimum_size()) if visible else Rect2()


# "Day 1, getting ready, 3:20 pm". A pause belongs to the day that's about to start.
static func when(view: Dictionary) -> String:
	if view.over:
		return "Evening's over"
	if view.phase == "pause":
		return "Before day %d" % view.day
	var minutes := int(DayLight.hour(view) * 60.0) / CLOCK_STEP_MINUTES * CLOCK_STEP_MINUTES
	return "Day %d, %s, %d:%02d pm" % [view.day, PHASES[view.phase], minutes / 60 - 12, minutes % 60]


static func _note(inside: Control, paper: Color, ink: Color) -> PanelContainer:
	var out := PanelContainer.new()
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.add_theme_stylebox_override("panel", NoteLook.box(paper, ink))
	out.add_child(inside)
	return out
