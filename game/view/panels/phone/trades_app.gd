class_name TradesApp
extends VBoxContainer

# My trades on the phone (Trades): how far along I am, my perks (Perks) as a small tree, and beside it the one I've clicked, with what it
# shows me once it's mine. Only ever mine: nobody's shown anyone else's. With more than one trade open, there's a button for each.

const TITLE := "Trades"
const NOT_YET := "Nothing to learn here yet. Trades turn up as the stop grows."
const HOW := {
	Trades.COOK: "You learn when people buy meals you've made, and more the better they are. Friends who cook too learn from each other's.",
	Trades.BAKER: "You learn when people buy what you've baked, or a sandwich somebody else made on your bread, and more the better it is. Get it out of the oven as soon as it's ready. Friends who bake too learn from each other's.",
	Trades.GROWER: "You learn when people buy crops you've planted, meals with them in, or bread and pastries from your wheat. If you made it too, you only learn the cooking or baking, till that's level 10. Better crops teach more. Water them, and pick them the day they're ripe. Friends can do both for you. If only staff touch them, the best they can be is Good. Friends who grow too learn from each other's.",
	Trades.MINER: "You learn when ore you've brought up is poured into bars or a tool, whoever pours it. The more evenly the wedges went in, the more it teaches. You only learn from your own, and what you dig while a friend two levels ahead of you is on teaches double.",
}
const ASKS := "Take this further?"
const COSTS := {1.0: "Levels 6 to 10 take the usual amount of learning. The next trade you take this far will take half as much again, so start with your favourite. You can swap once, before it gets to level 7.",
	1.5: "It'd be your second. Levels 6 to 10 take half as much learning again.",
	2.0: "It'd be your third. Levels 6 to 10 take double the learning.", 2.5: "It'd be your fourth. Levels 6 to 10 take two and a half times as much learning.", 3.0: "Levels 6 to 10 take three times as much learning."}
const NO_RUSH := "Till you say, you stay at level 5 and what you learn is kept for you."
const FURTHER := "Take it further"
const IS_FIRST := "This is your first trade."
const MAKE_FIRST := "Make this my first"
const SWAPS := "This would be quicker to learn from here, and %s slower. You keep both levels. You can only swap once, and before your first gets to level 7."
const WAITING := "%d kept for you"
const LEVEL := "%s, level %d"
const SO_FAR := "%d of %d to level %d"
const TO_PICK := "You've got %d perks to pick. Click one to see what it does."
const ONE_TO_PICK := "You've got a perk to pick. Click one to see what it does."
const WAITS := "Your next pick waits for the stop to grow."
const NEXT_AT := "You get a perk to pick at level %d."
const ALL_YOURS := "Every perk's yours."
const YOURS := "Yours"
const PICK := "Pick this"
const NOBODY := {Trades.COOK: "Nobody yet. Some who like your food will be back.", Trades.BAKER: "Nobody yet. Some who like your baking will be back.",
	Trades.GROWER: "Nobody yet. Some who like what you grow will be back."}
const MORE := "And %d more."
const MOST_SHOWN := 8
const ON_BOARD := {Trades.COOK: "Which dish is yours?", Trades.BAKER: "Which bake is yours?", Trades.GROWER: "Which crop is yours?"}
const NONE_KNOWN := {Trades.COOK: "Make something first.", Trades.BAKER: "Bake something first.", Trades.GROWER: "Plant something first."}
const NOTHING := "None"
const EGGS_TOO := "You also learn when a thunder egg you've split sells."
const TO_POUR := "%s of your ore %s waiting to be poured."
const NONE_DUG := "Nothing yet. Split a rock down the mine."
const EGGS := "%d thunder %s"
const BEST := "Your best split gave %s."
const BEST_CLEAN := "Your best split gave %s, with every wedge gold."
const ON_METAL := "Which one says it's your metal? It goes on the nearest."
const NO_METAL := "Nothing here yet. It has to be made with metal you've brought up yourself, and with nobody else's mark on it."
const NO_BOARD := "No menu board's showing it right now."
const NO_SIGN := "It isn't up on the road sign right now."
const SHARED := "%s signs it too, so you take a day each."
const SHARED_BY := "%s sign it too, so you take a day each."
const HEARS := ["trade", "miner", "mine", "build", "further", "perks", "unlock", "face", "know", "last_on", "morning", "renamed", "promo_lit", "promote", "nadine"]
const NADINES := "Nadine's page"
const WORDS := Brush.WORDS - 1
const INNER := ParkingApp.INNER
# How often it looks at who's due again.
const LOOKS_EVERY := 5.0

var trade := Trades.COOK
var map := PerkMap.new(Trades.COOK)
var pick_button: ChunkyButton = null
var page_button: ChunkyButton = null
# {dish: its button}, and "" for none.
var dish_buttons := {}
# {trade: its button}.
var trade_buttons := {}
var _tabs := Chunky.row([], 6)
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
var _progress := []


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(Chunky.row([PhonePanel.head(TITLE), _tabs, _level], 10))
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


# The trade and the perk I'm looking at, for the phone to come back to.
func where() -> Variant:
	return [trade, map.picked_perk]


func go_to(page: Variant) -> void:
	if page is Array and page.size() == 2 and Perks.OF.has(page[0]):
		show_trade(page[0])
		if Perks.OF[trade].has(page[1]):
			pick(page[1])


func show_trade(which: String) -> void:
	if trade == which:
		# The one I'm on again goes back to what's said about it.
		pick("")
		return
	trade = which
	map.trade = which
	map.picked_perk = ""
	_progress = []
	_shown = []
	_scroll.scroll_vertical = 0
	_is_stale = true
	refresh()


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
	var open := Perks.open_ones(state)
	if not trade in open and not open.is_empty():
		show_trade(open[0])
		return
	var is_open := not open.is_empty()
	_show_tabs(open)
	_none.visible = not is_open
	_body.visible = is_open
	_level.visible = is_open
	if not is_open:
		return
	_show_level(Trades.progress(state, me, trade), Trades.learnt(state, me, trade) - Trades.to_reach(Trades.FREE_TO, trade))
	map.perks = shown_perks(state, me, trade)
	var parts := parts_of(state, me, trade, map.picked_perk)
	if parts != _shown:
		_shown = parts
		_fill(parts)


func _is_pointed_at() -> bool:
	return is_instance_valid(pick_button) and pick_button.is_hovered() or is_instance_valid(page_button) and page_button.is_hovered() or trade_buttons.values().any(func(button): return button.is_hovered()) or dish_buttons.values().any(func(button): return button.is_hovered())


# With only one trade, there's nothing to choose.
func _show_tabs(open: Array) -> void:
	_tabs.visible = open.size() > 1
	if open != trade_buttons.keys():
		for button in _tabs.get_children():
			_tabs.remove_child(button)
			button.queue_free()
		trade_buttons = {}
		for one: String in open:
			var button := ChunkyButton.new([{"words": Trades.NAMES[one], "size": WORDS}], show_trade.bind(one))
			trade_buttons[one] = button
			_tabs.add_child(button)
	for one: String in trade_buttons:
		trade_buttons[one].is_main = one == trade


# kept is what's been learnt past level 5, for a trade that waits for me to say.
func _show_level(at: Dictionary, kept: float) -> void:
	if [at, kept] == _progress:
		return
	_progress = [at, kept]
	_level.text = LEVEL % [Trades.NAMES[trade], at.level]
	_so_far.text = SO_FAR % [floori(at.so_far), roundi(at.need), at.level + 1] if at.need > 0.0 else TradeBar.TOP if at.level == Trades.MOST else WAITING % floori(kept)
	for part in _bar.get_children():
		_bar.remove_child(part)
		part.queue_free()
	_bar.add_child(TreeApp.Bar.new(floori(at.so_far), roundi(at.need)) if at.need > 0.0 else TreeApp.Bar.new(1, 1))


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
	var out := [["title", about.name, YOURS if is_mine else ""], ["words", Perks.words(state, trade, perk), Brush.LIGHT]]
	if not is_mine:
		var why := Perks.why_not(state, me, trade, perk)
		out.append(["pick", perk] if why == "" else ["words", why, Chunky.FAINT])
	elif perk == Perks.REMEMBERED:
		out.append_array(_regular_parts(state, me, trade))
	elif perk == Perks.TALLY:
		out.append_array(_tally_parts(state, me))
	elif perk == Perks.YOUR_MARK:
		var at := Miners.marked_by(state, me)
		var kinds := Miners.can_mark(state, me)
		out.append_array([["words", ON_METAL, Chunky.FAINT], ["metal", kinds, state.builds[at].what if at != 0 else ""]] if not kinds.is_empty() else [["words", NO_METAL, Chunky.FAINT]])
	elif perk == Perks.SIGNATURE:
		out.append_array(_dish_parts(state, me, trade))
	return out


static func _about_parts(state: Dictionary, me: String, trade: String) -> Array:
	var out := []
	var order := Trades.further(state, me)
	if trade in Trades.asks(state, me):
		out.append_array([["title", ASKS, ""], ["words", COSTS[Trades.times(state, me, trade)], Brush.LIGHT], ["ask", "further", FURTHER], ["words", NO_RUSH, Chunky.FAINT]])
	var many := Perks.to_pick(state, me, trade)
	var next := Perks.next_at(state, me, trade)
	if many > 0:
		out.append(["words", ONE_TO_PICK if many == 1 else TO_PICK % many, TreeApp.GOOD])
	elif Perks.picks(state, me, trade) > 0:
		out.append(["words", WAITS, Chunky.FAINT])
	else:
		out.append(["words", NEXT_AT % next if next > 0 else ALL_YOURS, Chunky.FAINT])
	if Nadine.is_in_pen(state):
		out.append(["page"])
	# After what there is to do, as it's long enough to push that off the bottom in a small window.
	var waits := Miners.waiting(state, me) if trade == Trades.MINER else 0
	if waits > 0:
		out.append(["words", TO_POUR % ["%d %s" % [waits, "lump" if waits == 1 else "lumps"], "is" if waits == 1 else "are"], Brush.LIGHT])
	out.append(["words", HOW[trade], Brush.LIGHT])
	# Not till somebody's come across one.
	if trade == Trades.MINER and ThunderEggs.items().any(func(egg): return Discovered.knows(state, egg)):
		out.append(["words", EGGS_TOO, Brush.LIGHT])
	if order.size() > 1 and order[0] == trade:
		out.append(["words", IS_FIRST, Chunky.FAINT])
	elif Trades.can_be_first(state, me, trade):
		out.append_array([["ask", "first_trade", MAKE_FIRST], ["words", SWAPS % Trades.NAMES[order[0]], Chunky.FAINT]])
	return out


static func _tally_parts(state: Dictionary, me: String) -> Array:
	var mine := Miners.of(state, me)
	var all: Dictionary = mine.get("all", {})
	if all.is_empty():
		return [["words", NONE_DUG, Chunky.FAINT]]
	var out := []
	for ore: String in Deposits.ORES.values():
		if all.has(ore):
			out.append(["words", Things.some(ore, all[ore]) + ".", Brush.LIGHT])
	var eggs: int = ThunderEggs.items().reduce(func(sum, egg): return sum + all.get(egg, 0), 0)
	if eggs > 0:
		out.append(["words", EGGS % [eggs, "egg" if eggs == 1 else "eggs"] + ".", Brush.LIGHT])
	if mine.has("best"):
		out.append(["words", (BEST_CLEAN if mine.best.care > 0.999 else BEST) % Things.some(mine.best.what, mine.best.many), Brush.LIGHT])
	return out


static func _regular_parts(state: Dictionary, me: String, trade: String) -> Array:
	var ids := FamiliarFaces.theirs(state, me, trade)
	if ids.is_empty():
		return [["words", NOBODY[trade], Chunky.FAINT]]
	var out := []
	for id: int in ids.slice(0, MOST_SHOWN):
		var face := FamiliarFaces.of(state, id)
		out.append(["regular", id, face.kind, RestTalk.name_of(state, id), FamiliarFaces.ate_words(face, me, trade), FamiliarFaces.due_words(state, face)])
	if ids.size() > MOST_SHOWN:
		out.append(["words", MORE % (ids.size() - MOST_SHOWN), Chunky.FAINT])
	return out


static func _dish_parts(state: Dictionary, me: String, trade: String) -> Array:
	var mine := Perks.signs(state, me, trade)
	var dishes := Perks.to_sign(state, trade, mine)
	if dishes.is_empty():
		return [["words", NONE_KNOWN[trade], Chunky.FAINT]]
	var out := [["words", ON_BOARD[trade], Chunky.FAINT], ["dishes", dishes, mine]]
	if mine != "":
		var others: Array = state.get("perks", {}).keys().filter(func(id): return id != me and Perks.signs(state, id, trade) == mine and Whose.name_of(state, id) != "") \
			.map(func(id): return Whose.name_of(state, id))
		others.sort()
		if not others.is_empty():
			out.append(["words", (SHARED if others.size() == 1 else SHARED_BY) % Things.names(others), Brush.LIGHT])
		if trade == Trades.GROWER:
			if not mine in state.get("promotes", []):
				out.append(["words", NO_SIGN, Chunky.FAINT])
		elif not state.get("promo_lit", Promotion.NOTHING_LIT).boards.values().any(func(board): return board.meal == mine):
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
		"ask":
			pick_button = ChunkyButton.new([{"words": part[2]}], func(): Session.ask(part[1], {"trade": trade}), true)
			pick_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			return pick_button
		"page":
			page_button = ChunkyButton.new([{"icon": "notebook"}, {"words": NADINES, "size": WORDS}], func(): Session.ask("nadines_page"))
			page_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			return page_button
		"regular":
			var picture := Faces.of(Known.look_of(Session.state, part[1], part[2]))
			var shot := ContactsApp.StaffFaceBig.new(picture)
			shot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			var room := INNER - picture.get_size().x * Brush.new(self).each * 2.0 - 8.0
			return Chunky.row([shot, Chunky.stack([PhonePanel.words(part[3], WORDS, Brush.LIGHT, room), PhonePanel.words(part[4], WORDS - 1, Chunky.FAINT, room),
				PhonePanel.words(part[5], WORDS - 1, Chunky.FAINT, room)], 1)], 8)
		"metal":
			var list := Chunky.stack([], 6)
			for what: String in part[1] + [""]:
				var button := ChunkyButton.new([{"words": Things.BUILDS[what].name if what != "" else NOTHING, "size": WORDS}], func(): Session.ask("metal_mark", {"what": what}), what == part[2])
				button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				dish_buttons[what] = button
				list.add_child(button)
			return list
		"dishes":
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 6)
			flow.add_theme_constant_override("v_separation", 6)
			flow.custom_minimum_size.x = INNER
			flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for dish: String in part[1] + [""]:
				var button := ChunkyButton.new([{"icon": dish}] if dish != "" else [{"words": NOTHING, "size": WORDS}],
					func(): Session.ask("signature", {"trade": trade, "dish": dish}), dish == part[2])
				button.tooltip_text = "" if dish == "" else Promotion.short_name(dish) if trade == Trades.GROWER else MealOrders.dish_words(dish)
				dish_buttons[dish] = button
				flow.add_child(button)
			return flow
	return PhonePanel.words(part[1], WORDS, part[2], INNER)
