class_name SiteInventory
extends Node

signal item_listed(item: Item)
signal item_removed(item: Item)
signal listing_result(item: Item, succeeded: bool)
signal removal_result(item: Item, succeeded: bool)

var _inventory: Array[Item] = []
var _sold_items: Array[Item] = []

func list_item(item: Item) -> bool:
	if item == null:
		push_warning("Cannot list a null item.")
		listing_result.emit(item, false)
		return false
	if _inventory.has(item) or _sold_items.has(item):
		listing_result.emit(item, false)
		return false

	_inventory.append(item)
	item_listed.emit(item)
	listing_result.emit(item, true)
	return true

func remove_item(item: Item) -> bool:
	if item == null or not _inventory.has(item):
		push_warning("Cannot remove an item that is not currently listed.")
		removal_result.emit(item, false)
		return false

	_inventory.erase(item)
	_sold_items.append(item)
	item_removed.emit(item)
	removal_result.emit(item, true)
	return true

func get_listed_items() -> Array[Item]:
	return _inventory.duplicate()