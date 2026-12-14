class_name Lobby
extends Control

# Along the bottom while everyone gets together at the stop: the jobs, who has which, what we're waiting for, what
# the game keeps, and the host's way on. The host's address is in the corner.

const MARGIN := 12.0
const GAP := 8.0
const WIDEST_CARD := 420.0
# Room for the longest words over the cards.
const LEAST_WIDTH := 860.0

var _cards := Chunky.row([], int(GAP))
var _status := Chunky.label("", Brush.WORDS + 2)
var _early_test := Chunky.paragraph("", LEAST_WIDTH, Brush.WORDS - 1, Chunky.FAINT)
var _share := ChunkyButton.new([{"icon": "swap"}, {"words": "Share out the jobs"}], Session.share_out_jobs)
var _practice := ChunkyButton.new([{"icon": "knife"}, {"words": "Practice first"}], func(): Session.start_practice(Session.jobs), true)
var _start := ChunkyButton.new([{"icon": "ready"}, {"words": "Start day 1"}], func(): Session.start_evening(1, Session.jobs))
var _invite: Invite = null
var _bar: VBoxContainer
var _top: HBoxContainer
var _shown_cards := []


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_share.tooltip_text = "Gives a job to everyone without one"
	_practice.tooltip_text = "Five minutes to try things. Nothing counts."
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_top = Chunky.row([_status, _share, _start, _practice])
	_top.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_early_test.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_early_test.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar = Chunky.stack([_top, _cards, _early_test], int(GAP))
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_bar)


func _ready() -> void:
	if Session.is_host():
		_invite = Invite.new()
		_invite.position = Vector2(MARGIN, MARGIN)
		add_child(_invite)
	resized.connect(func():
		_shown_cards = []
		show_jobs())
	show_jobs()


# Whenever the people or their jobs change.
func show_jobs() -> void:
	var players := Session.looks.keys()
	if players.is_empty():
		return
	if _shown_cards != CrewJobs.cards(players.size()):
		_make_cards()
	for card: JobCard in _cards.get_children():
		var who := players.filter(func(player): return Session.jobs.get(player, "") == card.badge)
		card.show_who(who, CrewJobs.can_take(Session.jobs, players, Session.me, card.badge))
	_status.text = LobbyWords.status(Session.jobs, players, Session.me)
	_early_test.text = LobbyWords.early_test(players, Session.me)
	var is_everyone_set := CrewJobs.still_picking(Session.jobs, players).is_empty()
	_share.visible = Session.is_host() and not is_everyone_set
	for button in [_practice, _start]:
		button.visible = LobbyWords.can_start(Session.jobs, players, Session.me)


func covers() -> Array:
	return [_bar.get_global_rect()] + ([] if _invite == null else [_invite.get_global_rect()])


func _make_cards() -> void:
	_shown_cards = CrewJobs.cards(Session.looks.size())
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	var room := size.x - MARGIN * 2.0 - GAP * (_shown_cards.size() - 1)
	var widest := room if _shown_cards.size() == 1 else WIDEST_CARD
	var width := minf(floorf(room / _shown_cards.size()), widest)
	for badge in _shown_cards:
		_cards.add_child(JobCard.new(badge, width))
	_top.custom_minimum_size.x = maxf((width + GAP) * _shown_cards.size() - GAP, LEAST_WIDTH)
