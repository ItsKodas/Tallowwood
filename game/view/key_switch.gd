class_name KeySwitch
extends RefCounted

# Who has the keyboard. While a panel or a text box has taken it, nobody walks and E does nothing else.
# Whoever takes it gives it back, or it comes back by itself once they're gone.

var _takers: Array[int] = []


func take(who: Object) -> void:
	if not _takers.has(who.get_instance_id()):
		_takers.append(who.get_instance_id())


func give_back(who: Object) -> void:
	_takers.erase(who.get_instance_id())


func are_free() -> bool:
	_takers.assign(_takers.filter(is_instance_id_valid))
	return _takers.is_empty()


# Nobody but this one has taken it.
func are_free_but(who: Object) -> bool:
	return are_free() or _takers == [who.get_instance_id()]
