extends RefCounted
class_name EncounterQueue

const MAX_ENCOUNTERS := 5
var _items: Array[Dictionary] = []

func enqueue(monster: Dictionary) -> bool:
	if _items.size() >= MAX_ENCOUNTERS:
		return false
	_items.append(monster.duplicate(true))
	return true

func has_encounters() -> bool:
	return not _items.is_empty()

func size() -> int:
	return _items.size()

func peek() -> Dictionary:
	return _items[0].duplicate(true) if has_encounters() else {}

func pop() -> Dictionary:
	return _items.pop_front() if has_encounters() else {}

func to_array() -> Array[Dictionary]:
	return _items.duplicate(true)

func restore(items: Array) -> void:
	_items.clear()
	for item in items:
		if _items.size() >= MAX_ENCOUNTERS:
			break
		if item is Dictionary:
			_items.append(item.duplicate(true))
