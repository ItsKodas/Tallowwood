class_name Pockets
extends RefCounted

# Everything someone has to use: their hotbar, then the storage they can use, nearest first. It's a working copy, so nothing
# happens until keep(), and taking or giving either all works or changes nothing.

var _land: Homestead
var _name: String
var _bar: Array
# {id: slots}, in order.
var _stores := {}


# without is storage that's about to go. The storage is what's used from the spot, or from where they are if there isn't one.
func _init(land: Homestead, name: String, without := 0, spot: Variant = null) -> void:
	_land = land
	_name = name
	# Staff have no hotbar.
	_bar = land.state.people[name].bar.duplicate(true) if land.state.people.has(name) else []
	for id in Homestead.storage_for(land.state, land.spot_of(name) if spot == null else spot, spot != null):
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


func give(goods: Dictionary, storage_first := false) -> bool:
	var bar := _bar.duplicate(true)
	var stores := _stores.duplicate(true)
	if give_what_fits(goods, storage_first).is_empty():
		return true
	_bar = bar
	_stores = stores
	return false


# And says what didn't: {item: many}.
func give_what_fits(goods: Dictionary, storage_first := false) -> Dictionary:
	var over := {}
	for item in goods:
		var left: int = goods[item] if storage_first else Bag.put(_bar, item, goods[item])
		for id in _stores:
			if left > 0 and not Things.is_loose(_land.state.builds[id].what) and Homestead.takes(_land.state.builds[id].what, item):
				left = Bag.put(_stores[id], item, left)
		if left > 0 and storage_first:
			left = Bag.put(_bar, item, left)
		if left > 0:
			over[item] = left
	return over


# The storage further off than that, for what can't go anywhere else.
func reach_everywhere() -> void:
	for id in Homestead.storage_near(_land.state, _land.spot_of(_name), INF):
		if not _stores.has(id):
			_stores[id] = _land.state.builds[id].slots.duplicate(true)


func keep() -> void:
	if _land.state.people.has(_name) and _bar != _land.state.people[_name].bar:
		_land.set_person(_name, {"bar": _bar})
	for id in _stores:
		if _stores[id] != _land.state.builds[id].slots:
			_land.set_build(id, {"slots": _stores[id]})
