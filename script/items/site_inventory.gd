class_name SiteInventory
extends Node

signal item_listed(item: Item, seller_name: String)
signal item_removed(item: Item, buyer_name: String)
signal listing_result(item: Item, seller_name: String, succeeded: bool)
signal removal_result(item: Item, buyer_name: String, succeeded: bool)

@export var item_pool: Array[Item] = []

var _inventory: Array[Item] = []
var _listing_sellers: Dictionary = {}
var _listing_item_types: Dictionary = {}
var _seller_listed_types: Dictionary = {}

func list_random_available_item(seller_name: String) -> bool:
	var seller_types: Array = _seller_listed_types.get(seller_name, [])
	var available_items: Array[Item] = []
	for item: Item in item_pool:
		if item != null \
		and not _has_item_type(seller_types, item) \
		and not _has_item_type(available_items, item):
			available_items.append(item)

	if available_items.is_empty():
		listing_result.emit(null, seller_name, false)
		return false

	var item_type: Item = available_items.pick_random()
	var item := item_type.duplicate(true) as Item
	if item == null:
		push_error("SiteInventory could not create a listing from an item pool resource.")
		listing_result.emit(null, seller_name, false)
		return false

	seller_types.append(item_type)
	_seller_listed_types[seller_name] = seller_types
	_inventory.append(item)
	_listing_sellers[item] = seller_name
	_listing_item_types[item] = item_type
	item_listed.emit(item, seller_name)
	listing_result.emit(item, seller_name, true)
	return true

func remove_item(item: Item, buyer_name: String) -> bool:
	if item == null or not _inventory.has(item):
		push_warning("Cannot remove an item that is not currently listed.")
		removal_result.emit(item, buyer_name, false)
		return false

	var seller_name: String = _listing_sellers[item]
	var item_type: Item = _listing_item_types[item]
	var seller_types: Array = _seller_listed_types[seller_name]
	seller_types.erase(item_type)
	if seller_types.is_empty():
		_seller_listed_types.erase(seller_name)
	else:
		_seller_listed_types[seller_name] = seller_types

	_inventory.erase(item)
	_listing_sellers.erase(item)
	_listing_item_types.erase(item)
	item_removed.emit(item, buyer_name)
	removal_result.emit(item, buyer_name, true)
	return true

func get_listed_items() -> Array[Item]:
	return _inventory.duplicate()

func get_seller_name(item: Item) -> String:
	return _listing_sellers.get(item, "Marketplace seller")

func _has_item_type(items: Array, candidate: Item) -> bool:
	var candidate_name := candidate.item_name.strip_edges().to_lower()
	for item: Item in items:
		if item == candidate:
			return true
		if not candidate_name.is_empty() \
		and item.item_name.strip_edges().to_lower() == candidate_name:
			return true
	return false