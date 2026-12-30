extends Node
class_name ItemInventory

signal item_changed(item_id: StringName)
signal item_used(item_id: StringName)

var held_item: StringName = &""

func has_item() -> bool:
	return held_item != &""

func give_item(item_id: StringName) -> bool:
	if item_id == &"" or has_item():
		return false
	held_item = item_id
	item_changed.emit(held_item)
	return true

func use_item() -> StringName:
	if not has_item():
		return &""
	var used := held_item
	held_item = &""
	item_changed.emit(held_item)
	item_used.emit(used)
	return used

func discard_item() -> void:
	if not has_item():
		return
	held_item = &""
	item_changed.emit(held_item)
