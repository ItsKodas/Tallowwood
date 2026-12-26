class_name FieldMap
extends StorageMap

# The Farming app's map: the Storage app's, always on its Zones tab, with fields in the zones' place. What's growing shows as
# itself instead of how full the storage is.

# What a crop's drawn as when its tiles are too small for its picture.
const CROP_COLORS := {"radishes": Color("e0567f"), "lettuces": Color("8fce5a"), "tomatoes": Color("e8483a"), "strawberries": Color("ff7d8c"),
	"pumpkins": Color("ef8a2c"), "pineapples": Color("ffd45c"), "potatoes": Color("c99568"), "wheat": Color("e6c35c"),
	"beetroot": Color("a8386a"), "sweet_corn": Color("ffe066"), "sweet_potatoes": Color("d9794a"), "watermelons": Color("5fae5a")}


func _init() -> void:
	super()
	mode = ZONES
	shows_kept_out = false


func zones_in(state: Dictionary) -> Dictionary:
	return state.get("fields", {})


func _lookup_in(state: Dictionary) -> Dictionary:
	return Paddocks.lookup(state)


# Each crop on its soil, whole and in whole pixels. In the field that's picked, where a crop's still to go in shows it faintly,
# so the strips can be seen before anything's planted.
func _draw_crops(state: Dictionary, shown: Rect2i) -> void:
	for cell: Vector2i in state.soil:
		var soil: Dictionary = state.soil[cell]
		if shown.has_point(cell) and Garden.is_planted(soil):
			_draw_crop(cell, soil.what, 0.4 if Garden.is_dead(soil) else 1.0)
	for cell: Vector2i in zones_in(state).get(zone_id, {}).get("cells", {}):
		var crop := Paddocks.crop_for(state, cell)
		if crop != "" and shown.has_point(cell) and not Garden.is_planted(state.soil.get(cell, {})):
			_draw_crop(cell, crop, 0.4)


func _draw_crop(cell: Vector2i, crop: String, alpha: float) -> void:
	var picture := Icons.texture(crop)
	var big := picture.get_size()
	var middle := to_window(Vector2(cell) + Vector2.ONE * 0.5)
	var times := floorf(tile / maxf(big.x, big.y))
	if times < 1.0:
		var side := maxf(roundf(tile * 0.5), 2.0)
		draw_rect(Rect2((middle - Vector2.ONE * side / 2.0).round(), Vector2.ONE * side), Color(CROP_COLORS[crop], alpha))
		return
	draw_texture_rect(picture, Rect2((middle - big * times / 2.0).round(), big * times), false, Color(1.0, 1.0, 1.0, alpha))


# Over the fields' tint, so the crops keep their own colours.
func _draw_zones(state: Dictionary, shown: Rect2i) -> void:
	super(state, shown)
	_draw_crops(state, shown)


# These are about storage, which isn't what this is for.
func _draw_back_store(_state: Dictionary) -> void:
	pass


func _draw_storage(_state: Dictionary) -> void:
	pass


func _draw_fill(_state: Dictionary) -> void:
	pass


func _draw_marks(_state: Dictionary) -> void:
	pass
