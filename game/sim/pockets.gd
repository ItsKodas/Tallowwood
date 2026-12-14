class_name Pockets
extends RefCounted

# Everything someone has to use: their hotbar, then the storage near them, nearest first. It's a working copy, so nothing
# happens until keep(), and taking or giving either all works or changes nothing.

var _land: Homestead
var _name: String
var _bar: Array
# {id: slots}, in order.
var _stores := {}


# without is storage that's about to go. The storage is what's near the spot, or near them if there isn't one.
func _init(land: Homestead, name: String, without := 0, spot: Variant = null) -> void:
	_land = land
	_name = name
	_bar = land.state.people[name].bar.duplicate(true)
	for id in Homestead.storage_near(land.state, land.spot_of(name) if spot == null else spot, Homestead.USES_STORAGE_WITHIN):
		if id != without:
			_stores[id] = land.state.builds[id].slots.duplicate(true)


func count(item: String) -> int:
	return _stores.values().reduce(func(sum, slots): return sum + Bag.count(slots, item), Bag.count(_bar, item))


func take(goods: Dictionary) -> bool:
	if not goods.keys().all(func(item): return count(item) >= goods[item]):
		return false
	for item in goods:
		var owed: int = goods[item] - Bag.take(_bar, item, goods[item])
		for slots in _stores.values():
			owed -= Bag.take(slots, item, owed)
	return true


# Swaps one lot of goods for another.
func swap(takes: Dictionary, gives: Dictionary) -> bool:
	var bar := _bar.duplicate(true)
	var stores := _stores.duplicate(true)
	if take(takes) and give_what_fits(gives).is_empty():
		return true
	_bar = bar
	_stores = stores
	return false


func give(goods: Dictionary) -> bool:
	var bar := _bar.duplicate(true)
	var stores := _stores.duplicate(true)
	if give_what_fits(goods).is_empty():
		return true
	_bar = bar
	_stores = stores
	return false


# And says what didn't: {item: many}.
func give_what_fits(goods: Dictionary) -> Dictionary:
	var over := {}
	for item in goods:
		var left := Bag.put(_bar, item, goods[item])
		for id in _stores:
			if left > 0 and not Things.is_loose(_land.state.builds[id].what) and Homestead.takes(_land.state.builds[id].what, item):
				left = Bag.put(_stores[id], item, left)
		if left > 0:
			over[item] = left
	return over


# The storage further off than that, for what can't go anywhere else.
func reach_everywhere() -> void:
	for id in Homestead.storage_near(_land.state, _land.spot_of(_name), INF):
		if not _stores.has(id):
			_stores[id] = _land.state.builds[id].slots.duplicate(true)


func keep() -> void:
	if _bar != _land.state.people[_name].bar:
		_land.set_person(_name, {"bar": _bar})
	for id in _stores:
		if _stores[id] != _land.state.builds[id].slots:
			_land.set_build(id, {"slots": _stores[id]})
