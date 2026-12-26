class_name TradesApp
extends VBoxContainer

# My trades on the phone (Trades): how far along I am, my perks (Perks) as a small tree, and beside it the one I've clicked, with what it
# shows me once it's mine. Only ever mine: nobody's shown anyone else's. There's only the Cook's so far.

const TITLE := "Trades"
const NOT_YET := "Nothing to learn here yet. Trades turn up as the stop grows."
const HOW := "You learn when people buy meals you've made, and more the better they are. Friends who cook too learn from each other's."
const LEVEL := "%s, level %d"
const SO_FAR := "%d of %d to level %d"
const TO_PICK := "You've got %d perks to pick. Click one to see what it does."
const ONE_TO_PICK := "You've got a perk to pick. Click one to see what it does."
const WAITS := "Your next pick waits for the stop to grow."
const NEXT_AT := "You get a perk to pick at level %d."
const ALL_YOURS := "Every perk's yours."
const YOURS := "Yours"
const PICK := "Pick this"
const NOBODY := "Nobody yet. Some who like your food will be back."
const MORE := "And %d more."
const MOST_SHOWN := 8
const ON_BOARD := "Which dish is yours?"
const NOTHING := "None"
const NO_BOARD := "No menu board's showing it right now."
const SHARED := "%s signs it too, so you take a day each."
const SHARED_BY := "%s sign it too, so you take a day each."
const HEARS := ["trade", "perks", "unlock", "face", "know", "last_on", "morning", "renamed", "promo_lit"]
const WORDS := Brush.WORDS - 1
const INNER := ParkingApp.INNER
# How often it looks at who's due again.
const LOOKS_EVERY := 5.0

var trade := Trades.COOK
var map := PerkMap.new(Trades.COOK)
var pick_button: ChunkyButton = null
# {dish: its button}, and "" for none.
var dish_buttons := {}
var _none := PhonePanel.words(NOT_YET, Brush.WORDS, Brush.LIGHT)
var _level := Chunky.label("", Brush.WORDS, TreeApp.GOOD)
var _so_far := Chunky.label("", WORDS, Chunky.FAINT)
var _bar := Chunky.stack([], 0)
var _body: HBoxContainer
var _below := Chunky.stack([], 8)
var _scroll := ChunkyScroll.new(_below)
var _is_stale := true
var _until_look := 0.0
var _shown := []
var _learnt := -1.0


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(Chunky.row([PhonePanel.head(TITLE), _level], 10))
	add_child(_none)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tree := ChunkyScroll.new(map)
	tree.at_most = 0.0
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := Chunky.stack([_bar, _so_far, tree], 6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.at_most = 0.0
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var panel := ChunkyPanel.new([_scroll], ParkingApp.PAD, 8)
	panel.line = PhonePanel.EDGE
	panel.custom_minimum_size.x = ParkingApp.WIDE
	_body = Chunky.row([left, panel], 10)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_body)
	map.picked.connect(pick)


func _ready() -> void:
	Session.changed.connect(func(change: Dictionary):
		if change.do in HEARS:
			_is_stale = true)
	get_window().size_changed.connect(func():
		_shown = []
		_is_stale = true)
	refresh()


# The perk I'm looking at, for the phone to come back to.
func where() -> Variant:
	return map.picked_perk


func go_to(page: Variant) -> void:
	if page is String and Perks.OF[trade].has(page):
		pick(page)


func pick(perk: String) -> void:
	if map.picked_perk != perk:
		_scroll.scroll_vertical = 0
	map.picked_perk = perk
	_is_stale = true
	refresh()


func _process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		_is_stale = true


# Looks every frame, but only works anything out when something's changed, and not while a button of its own is held down.
func refresh() -> void:
	if not _is_stale or not Session.is_in() or not is_inside_tree() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _is_pointed_at():
		return
	_is_stale = false
	var state := Session.state
	var me := Whose.id_of(state, Session.me)
	var is_open := Perks.is_open(state, trade)
	_none.visible = not is_open
	_body.visible = is_open
	_level.visible = is_open
	if not is_open:
		return
	_show_level(Trades.learnt(state, me, trade))
	map.perks = shown_perks(state, me, trade)
	var parts := parts_of(state, me, trade, map.picked_perk)
	if parts != _shown:
		_shown = parts
		_fill(parts)


func _is_pointed_at() -> bool:
	return is_instance_valid(pick_button) and pick_button.is_hovered() or dish_buttons.values().any(func(button): return button.is_hovered())


func _show_level(learnt: float) -> void:
	if learnt == _learnt:
		return
	_learnt = learnt
	var level := Trades.level_at(learnt)
	_level.text = LEVEL % [Trades.NAMES[trade], level]
	var need := Trades.to_reach(level + 1) - Trades.to_reach(level)
	var so_far := learnt - Trades.to_reach(level) if level < Trades.MOST else need
	_so_far.text = TradeBar.TOP if level == Trades.MOST else SO_FAR % [floori(so_far), roundi(need), level + 1]
	for part in _bar.get_children():
		_bar.remove_child(part)
		part.queue_free()
	_bar.add_child(TreeApp.Bar.new(floori(so_far), roundi(need)))


# What the map shows of each. One that waits for Research says nothing of what it is.
static func shown_perks(state: Dictionary, me: String, trade: String) -> Dictionary:
	var out := {}
	for perk: String in Perks.OF[trade]:
		var about: Dictionary = Perks.OF[trade][perk]
		if Perks.has(state, me, trade, perk):
			out[perk] = {"at": PerkMap.HAS, "name": about.name, "icon": about.icon, "tip": about.name}
		elif not Perks.can_show(state, trade, perk):
			out[perk] = {"at": PerkMap.HIDDEN, "name": "", "icon": "", "tip": Perks.FOR_LATER}
		else:
			var why := Perks.why_not(state, me, trade, perk)
			out[perk] = {"at": PerkMap.NEXT if why == "" else PerkMap.LATER, "name": about.name, "icon": about.icon, "tip": about.name if why == "" else "%s: %s" % [about.name, why]}
	return out


# What the panel says, as plain parts (see _made), so it's only made again when that changes.
static func parts_of(state: Dictionary, me: String, trade: String, perk: String) -> Array:
	if perk == "":
		return _about_parts(state, me, trade)
	if not Perks.has(state, me, trade, perk) and not Perks.can_show(state, trade, perk):
		return [["words", Perks.FOR_LATER, Chunky.FAINT]]
	var about: Dictionary = Perks.OF[trade][perk]
	var is_mine := Perks.has(state, me, trade, perk)
	var out := [["title", about.name, YOURS if is_mine else ""], ["words", about.words, Brush.LIGHT]]
	if not is_mine:
		var why := Perks.why_not(state, me, trade, perk)
		out.append(["pick", perk] if why == "" else ["words", why, Chunky.FAINT])
	elif perk == Perks.REMEMBERED:
		out.append_array(_regular_parts(state, me))
	elif perk == Perks.SIGNATURE:
		out.append_array(_dish_parts(state, me, trade))
	return out


static func _about_parts(state: Dictionary, me: String, trade: String) -> Array:
	var out := [["words", HOW, Brush.LIGHT]]
	var many := Perks.to_pick(state, me, trade)
	var level := Trades.level(state, me, trade)
	var next := Perks.PICKS_AT.filter(func(at): return at > level)
	if many > 0:
		out.append(["words", ONE_TO_PICK if many == 1 else TO_PICK % many, TreeApp.GOOD])
	elif Perks.picks(state, me, trade) > 0:
		out.append(["words", WAITS, Chunky.FAINT])
	else:
		out.append(["words", NEXT_AT % next[0] if not next.is_empty() else ALL_YOURS, Chunky.FAINT])
	return out


static func _regular_parts(state: Dictionary, me: String) -> Array:
	var ids := FamiliarFaces.theirs(state, me)
	if ids.is_empty():
		return [["words", NOBODY, Chunky.FAINT]]
	var out := []
	for id: int in ids.slice(0, MOST_SHOWN):
		var face := FamiliarFaces.of(state, id)
		out.append(["regular", id, face.kind, RestTalk.name_of(state, id), FamiliarFaces.ate_words(face, me), FamiliarFaces.due_words(state, face)])
	if ids.size() > MOST_SHOWN:
		out.append(["words", MORE % (ids.size() - MOST_SHOWN), Chunky.FAINT])
	return out


static func _dish_parts(state: Dictionary, me: String, trade: String) -> Array:
	var mine := Perks.signs(state, me, trade)
	# Only what the stop could make by now, or it'd give away what's still to come.
	var dishes: Array = Dishes.ALL.filter(func(dish): return dish == mine or Unlocks.is_open(state, Dishes.made_at(dish)))
	var out := [["words", ON_BOARD, Chunky.FAINT], ["dishes", dishes, mine]]
	if mine != "":
		var others: Array = state.get("perks", {}).keys().filter(func(id): return id != me and Perks.signs(state, id, trade) == mine and Whose.name_of(state, id) != "") \
			.map(func(id): return Whose.name_of(state, id))
		others.sort()
		if not others.is_empty():
			out.append(["words", (SHARED if others.size() == 1 else SHARED_BY) % Things.names(others), Brush.LIGHT])
		if not state.get("promo_lit", Promotion.NOTHING_LIT).boards.values().any(func(board): return board.meal == mine):
			out.append(["words", NO_BOARD, Chunky.FAINT])
	return out


func _fill(parts: Array) -> void:
	pick_button = null
	dish_buttons = {}
	for part in _below.get_children():
		_below.remove_child(part)
		part.queue_free()
	for part: Array in parts:
		_below.add_child(_made(part))


func _made(part: Array) -> Control:
	match part[0]:
		"title":
			var title := PhonePanel.words(part[1], Chunky.TITLE, Brush.LIGHT, INNER if part[2] == "" else INNER - 60.0)
			return Chunky.row([title, Chunky.label(part[2], WORDS, TreeApp.GOOD)], 6) if part[2] != "" else title
		"pick":
			pick_button = ChunkyButton.new([{"words": PICK}], func(): Session.ask("perk", {"trade": trade, "perk": part[1]}), true)
			pick_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			return pick_button
		"regular":
			var picture := Faces.of(Known.look_of(Session.state, part[1], part[2]))
			var shot := ContactsApp.StaffFaceBig.new(picture)
			shot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var room := INNER - picture.get_size().x * Brush.new(self).each * 2.0 - 8.0
			return Chunky.row([shot, Chunky.stack([PhonePanel.words(part[3], WORDS, Brush.LIGHT, room), PhonePanel.words(part[4], WORDS - 1, Chunky.FAINT, room),
				PhonePanel.words(part[5], WORDS - 1, Chunky.FAINT, room)], 1)], 8)
		"dishes":
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 6)
			flow.add_theme_constant_override("v_separation", 6)
			flow.custom_minimum_size.x = INNER
			flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for dish: String in part[1] + [""]:
				var button := ChunkyButton.new([{"icon": dish}] if dish != "" else [{"words": NOTHING, "size": WORDS}],
					func(): Session.ask("signature", {"trade": trade, "dish": dish}), dish == part[2])
				button.tooltip_text = MealOrders.dish_words(dish) if dish != "" else ""
				dish_buttons[dish] = button
				flow.add_child(button)
			return flow
	return PhonePanel.words(part[1], WORDS, part[2], INNER)
