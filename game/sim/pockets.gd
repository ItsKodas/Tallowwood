class_name Pockets
extends RefCounted

# Everything someone has to use: what they carry, then the storage they can use, nearest first. It's a working copy, so nothing
# happens until keep(), and taking or giving either all works or changes nothing.

var _land: Homestead
var _name: String
# What they carry, a working copy made by Carry.copy, or empty for staff.
var _bar: Dictionary
# {id: slots}, in order.
var _stores := {}
# Whether the storage was given, in the order it's taken from.
var _is_given := false


# without is storage that's about to go. The storage is what's used from the spot, or from where they are if there isn't one,
# or else ids, in that order.
func _init(land: Homestead, name: String, without := 0, spot: Variant = null, ids: Variant = null) -> void:
	_land = land
	_name = name
	# Staff have no hotbar.
	_bar = Carry.copy(land.state.people[name] if land.state.people.has(name) else {"bar": []})
	_is_given = ids is Array
	var found: Array = ids if _is_given else Homestead.storage_for(land.state, land.spot_of(name) if spot == null else spot, spot != null)
	for id in found:
		if id != without:
			_stores[id] = land.state.builds[id].slots.duplicate(true)


func count(item: String) -> int:
	return _stores.values().reduce(func(sum, slots): return sum + Bag.count(slots, item), Carry.count(_bar, item))


# The back store's goes before any shop's, so paying for things leaves what's for sale. took gets {item: [records]}, a record
# for each stack taken from (see Bag.take), so what's taken can be given back as old as it was.
func take(goods: Dictionary, took := {}) -> bool:
	if not goods.keys().all(func(item): return count(item) >= goods[item]):
		return false
	var order: Array = _stores.keys()
	if not _is_given:
		var state := _land.state
		order = order.filter(func(id): return Zones.zone_of(state, id) == 0) + order.filter(func(id): return Zones.zone_of(state, id) != 0)
	for item in goods:
		var records: Array = took.get_or_add(item, [])
		var owed: int = goods[item] - Carry.take(_bar, item, goods[item], records)
		for id in order:
			owed -= Bag.take(_stores[id], item, owed, records)
	return true


# likes is {item: stamp}: each item goes in as old as that (see Bag.put). An item with none is fresh today.
func give(goods: Dictionary, storage_first := false, likes := {}) -> bool:
	var bar := Carry.copy(_bar)
	var stores := _stores.duplicate(true)
	if give_what_fits(goods, storage_first, likes).is_empty():
		return true
	_bar = bar
	_stores = stores
	return false


# And says what didn't: {item: many}.
func give_what_fits(goods: Dictionary, storage_first := false, likes := {}) -> Dictionary:
	var over := {}
	for item in goods:
		var like: Dictionary = likes.get(item, {})
		var left: int = goods[item] if storage_first else Carry.put(_bar, item, goods[item], like)
		for id in Storing.wanting_first(_land.state, _stores.keys(), item):
			if left > 0 and not Things.is_loose(_land.state.builds[id].what) and Homestead.takes(_land.state.builds[id].what, item):
				left = Bag.put(_stores[id], item, left, like)
		if left > 0 and storage_first:
			left = Carry.put(_bar, item, left, like)
		if left > 0:
			over[item] = left
	return over


# The storage further off than that, for what can't go anywhere else.
func reach_everywhere() -> void:
	for id in Homestead.storage_near(_land.state, _land.spot_of(_name), INF):
		if not _stores.has(id):
			_stores[id] = _land.state.builds[id].slots.duplicate(true)


func keep() -> void:
	if _land.state.people.has(_name) and (_bar.bar != _land.state.people[_name].bar or _bar.pack != _land.state.people[_name].pack):
		_land.set_carried(_name, _bar)
	for id in _stores:
		if _stores[id] != _land.state.builds[id].slots:
			_land.set_build(id, {"slots": _stores[id]})
