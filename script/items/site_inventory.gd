class_name SiteInventory
extends Node

signal item_listed(item: Item)
signal item_removed(item: Item)

@export var item_pool: Array[Item] = []

var _inventory: Array[Item] = []
var _sold_items: Array[Item] = []

func list_item(item: Item) -> bool:
	if item == null:
		push_warning("Cannot list a null item.")
		return false
	if not item_pool.has(item):
		push_warning("Cannot list an item that is not in the item pool.")
		return false
	if _inventory.has(item) or _sold_items.has(item):
		return false

	_inventory.append(item)
	item_listed.emit(item)
	return true

func remove_item(item: Item) -> bool:
	if item == null or not _inventory.has(item):
		push_warning("Cannot remove an item that is not currently listed.")
		return false

	_inventory.erase(item)
	_sold_items.append(item)
	item_removed.emit(item)
	return true

func get_available_items() -> Array[Item]:
	var available: Array[Item] = []
	for item: Item in item_pool:
		if item != null and not _inventory.has(item) and not _sold_items.has(item) and not available.has(item):
			available.append(item)
	return available

func get_listed_items() -> Array[Item]:
	return _inventory.duplicate()