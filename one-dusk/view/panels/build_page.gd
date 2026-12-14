class_name BuildPage
extends RefCounted

# What can be built with planks, and buying more. Choosing one goes on to where it goes.


static func page(view: Dictionary, _me: String) -> Dictionary:
	if not Allowed.now("build", view):
		return {}
	var rows := [_bench_row(view), _parking_row(view)]
	if not view.today.planks_bought:
		rows.append(CratesPage.planks_row(view))
	return {"title": "Build something", "lines": ["%d planks left." % view.wood.planks], "rows": rows}


static func _bench_row(view: Dictionary) -> Dictionary:
	var short := _short(Tuning.BENCH_PLANKS, view)
	return {
		"key": "bench", "name": "A bench, %d planks" % Tuning.BENCH_PLANKS, "label": "A bench, %d planks" % Tuning.BENCH_PLANKS,
		"detail": "Seats three people, and they'll wait longer for their food." + short,
		"buttons": [] if short != "" else [{"text": "Build", "icon": "bench", "do": {
			"place": PlaceSpots.bench, "hint": "Click where the bench goes, between the yellow pegs", "focus": Rect2(Layout.BENCH_AREA).get_center()}}],
	}


static func _parking_row(view: Dictionary) -> Dictionary:
	var detail := "Three more squares for vehicles, at the end of the row. Once a day."
	if view.today.parking_built:
		detail = "We've stretched the yard once today. There's always tomorrow."
	elif not PlaceSpots.has_road_left(view):
		detail = "The yard can't stretch any further."
	else:
		detail += _short(Tuning.PARKING_PLANKS, view)
	return {
		"key": "parking", "name": "More parking, %d planks" % Tuning.PARKING_PLANKS, "label": "More parking, %d planks" % Tuning.PARKING_PLANKS, "detail": detail,
		"buttons": [] if not PlaceSpots.can_stretch(view) else [{"text": "Build", "icon": "parking", "do": {
			"place": PlaceSpots.parking, "hint": "Click the green squares to build there", "focus": PlaceSpots.row_middle(view)}}],
	}


static func _short(planks: int, view: Dictionary) -> String:
	return "" if view.wood.planks >= planks else " We're %d short." % (planks - view.wood.planks)
