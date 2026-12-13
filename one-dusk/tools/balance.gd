class_name Balance
extends SceneTree

const PLAYERS := 5
const BOARDS := [["parmy", "roll"], ["parmy", "salad"], ["roll", "salad"]]
const FIRES := ["flame", "smoke"]
const FOREVER := 1.0e9
const DAYS_PER_EVENING := [1, 2, 3]


func _initialize() -> void:
	print("evening day  best menu               best  if-guess  guess menu")
	for evening in [1, 2]:
		for d in [1, 2, 3, 4]:
			var top := best(evening, d)
			var guessed := best(evening, d, true)
			print("%7d %3d  %-22s %4d  %8d  %s" % [evening, d, _menu_name(top), top.takings, takings(evening, d, guessed.board, guessed.fire), _menu_name(guessed)])
		print("%7d  totals: best %d, one fixed menu %d" % [evening, best_total(evening), fixed_menu_total(evening)])
	quit()


static func best(evening: int, day: int, use_guess := false) -> Dictionary:
	var out := {"board": [], "fire": "", "takings": -1}
	for menu in _menus():
		var got := takings(evening, day, menu.board, menu.fire, use_guess)
		if got > out.takings:
			out = {"board": menu.board.duplicate(), "fire": menu.fire, "takings": got}
	return out


static func best_total(evening: int) -> int:
	var sum := 0
	for d in DAYS_PER_EVENING:
		sum += best(evening, d).takings
	return sum


static func fixed_menu_total(evening: int) -> int:
	var top := 0
	for menu in _menus():
		var sum := 0
		for d in DAYS_PER_EVENING:
			sum += takings(evening, d, menu.board, menu.fire)
		top = maxi(top, sum)
	return top


static func takings(evening: int, day: int, board: Array, fire: String, use_guess := false) -> int:
	var crowd: Dictionary = Evenings.day(evening, day, PLAYERS)["guess" if use_guess else "crowd"]
	var pay := _pay_table(evening, day, board, fire)
	return _best_split(board, pay, crowd)


static func _menus() -> Array:
	var out: Array = []
	for board in BOARDS:
		for fire in (FIRES if board.has("roll") else [""]):
			out.append({"board": board, "fire": fire})
	return out


static func _menu_name(result: Dictionary) -> String:
	return "%s%s" % ["+".join(result.board), (" " + result.fire) if result.fire != "" else ""]


static func _pay_table(evening: int, day: int, board: Array, fire: String) -> Dictionary:
	var out := {}
	for dish in board:
		out[dish] = {}
		for want in Evenings.WANTS:
			var best_pay := 0
			for plate in _plates(dish, evening, day, fire):
				best_pay = maxi(best_pay, Food.judge(dish, plate.parts, plate.splash, want, 0.0).pay)
			out[dish][want] = best_pay
	return out


static func _plates(dish: String, evening: int, day: int, fire: String) -> Array:
	var plates: Array = []
	var splashes: Array = [null, Food.make("pickle")]
	if dish == "salad":
		return [{"parts": [Food.make("tomato", "creek", _ripeness(evening, day, "creek")), Food.make("pickle"), Food.make("bread")], "splash": null}]
	for bed in ["hill", "creek"]:
		var sauce := _sauce(bed, _ripeness(evening, day, bed))
		for splash in splashes:
			if dish == "parmy":
				plates.append({"parts": [Food.make("chicken"), Food.make("cheese"), sauce], "splash": splash})
			else:
				plates.append({"parts": [_hot_beef(fire), Food.make("bread"), sauce], "splash": splash})
	for splash in splashes:
		if dish == "roll":
			plates.append({"parts": [_hot_beef(fire), Food.make("bread"), Food.make("pickle")], "splash": splash})
	return plates


static func _ripeness(evening: int, day: int, bed: String) -> int:
	var hill_first := evening == 1
	var plus_one := (bed == "hill") == hill_first
	return day + (1 if plus_one else 0)


static func _sauce(bed: String, ripeness: int) -> Dictionary:
	var raw := Food.make("tomato", bed, ripeness)
	var sauce := Food.cook(raw, "flame", (raw.kg - Tuning.MIN_KG) * Tuning.FIRE_SECONDS_PER_KG.flame)
	sauce.hot_until = FOREVER
	return sauce


static func _hot_beef(fire: String) -> Dictionary:
	var raw := Food.make("beef")
	var beef := Food.cook(raw, fire, (raw.kg - Tuning.MIN_KG) * Tuning.FIRE_SECONDS_PER_KG[fire])
	beef.hot_until = FOREVER
	return beef


static func _best_split(board: Array, pay: Dictionary, crowd: Dictionary) -> int:
	return _split_from(0, Tuning.CRATE_PORTIONS, Tuning.CRATE_PORTIONS, board, pay, crowd)


static func _split_from(index: int, room_a: int, room_b: int, board: Array, pay: Dictionary, crowd: Dictionary) -> int:
	if index == Evenings.WANTS.size():
		return 0
	var want: String = Evenings.WANTS[index]
	var top := -1
	for to_a in range(0, crowd[want] + 1):
		var to_b: int = crowd[want] - to_a
		if to_a > room_a or to_b > room_b:
			continue
		var rest := _split_from(index + 1, room_a - to_a, room_b - to_b, board, pay, crowd)
		if rest >= 0:
			top = maxi(top, rest + to_a * pay[board[0]][want] + to_b * pay[board[1]][want])
	return top
