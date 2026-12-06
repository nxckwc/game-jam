class_name SiteInventory
extends Node

signal item_listed(item: Item, seller_name: String)
signal item_removed(item: Item, buyer_name: String)
signal item_purchased(item: Listing, quantity: int, buyer_name: String)
signal listing_result(item: Item, seller_name: String, succeeded: bool)
signal removal_result(item: Item, buyer_name: String, succeeded: bool)
signal purchase_result(item: Listing, quantity: int, buyer_name: String, succeeded: bool)

@export var item_pool: Array[Item] = []

var _inventory: Array[Listing] = []
var _listing_sellers: Dictionary = {}
var _listing_item_types: Dictionary = {}
var _seller_listed_types: Dictionary = {}
var _cached_listings: Dictionary = {}
var _cached_max_quantities: Dictionary = {}
var _restocker: Restocker
var _buyer: Buyer

func _ready() -> void:
	_setup_buyer()
	_setup_restocker()
	_on_restock_requested()

func list_random_available_item(seller_name: String) -> bool:
	var available_items := _get_available_item_types(seller_name)

	if available_items.is_empty():
		listing_result.emit(null, seller_name, false)
		return false

	var item_type: Item = available_items.pick_random()
	var item := _create_listing(item_type, seller_name)
	if item == null:
		listing_result.emit(null, seller_name, false)
		return false

	var seller_types: Array = _seller_listed_types.get(seller_name, [])
	seller_types.append(item_type)
	_seller_listed_types[seller_name] = seller_types
	_inventory.append(item)
	_listing_sellers[item] = seller_name
	_listing_item_types[item] = item_type
	item_listed.emit(item, seller_name)
	listing_result.emit(item, seller_name, true)
	return true

func _get_available_item_types(seller_name: String) -> Array[Item]:
	var seller_types: Array = _seller_listed_types.get(seller_name, [])
	var available_items: Array[Item] = []
	for item: Item in item_pool:
		if item != null \
		and not _has_item_type(seller_types, item) \
		and not _has_item_type(available_items, item):
			available_items.append(item)

	return available_items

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

func purchase_item(item: Listing, quantity: int, buyer_name: String = "Player") -> bool:
	if item == null or not _inventory.has(item):
		push_warning("Cannot purchase an item that is not currently listed.")
		purchase_result.emit(item, quantity, buyer_name, false)
		return false
	if quantity < 1 or quantity > item.quantity:
		push_warning("Purchase quantity must be between 1 and the listing's available quantity.")
		purchase_result.emit(item, quantity, buyer_name, false)
		return false

	item.quantity -= quantity
	item_purchased.emit(item, quantity, buyer_name)
	purchase_result.emit(item, quantity, buyer_name, true)
	if item.quantity == 0:
		remove_item(item, buyer_name)
	return true

func get_listed_items() -> Array[Listing]:
	return _inventory.duplicate()

func get_seller_name(item: Item) -> String:
	return _listing_sellers.get(item, "Marketplace seller")

func _setup_buyer() -> void:
	_buyer = get_node_or_null("Buyer") as Buyer
	if _buyer == null:
		_buyer = Buyer.new()
		_buyer.name = "Buyer"

	if not item_listed.is_connected(_buyer.on_item_listed):
		item_listed.connect(_buyer.on_item_listed)
	if not item_removed.is_connected(_buyer.on_item_removed):
		item_removed.connect(_buyer.on_item_removed)
	if not item_purchased.is_connected(_buyer.on_item_purchased):
		item_purchased.connect(_buyer.on_item_purchased)
	if not _buyer.purchase_requested.is_connected(_on_bot_purchase_requested):
		_buyer.purchase_requested.connect(_on_bot_purchase_requested)
	if not _buyer.is_inside_tree():
		add_child(_buyer)

func _setup_restocker() -> void:
	_restocker = get_node_or_null("Restocker") as Restocker
	if _restocker == null:
		_restocker = Restocker.new()
		_restocker.name = "Restocker"

	if not _restocker.restock_requested.is_connected(_on_restock_requested):
		_restocker.restock_requested.connect(_on_restock_requested)
	if not _restocker.is_inside_tree():
		add_child(_restocker)

func _on_restock_requested() -> void:
	var available_item_count := _get_available_item_types("Restocker").size()
	var batch_size := _restocker.get_restock_batch_size(available_item_count)
	if batch_size == 0:
		list_random_available_item("Restocker")
		return

	for _index in range(batch_size):
		if not list_random_available_item("Restocker"):
			return

func _on_bot_purchase_requested(item: Listing, quantity: int, buyer_name: String) -> void:
	purchase_item(item, quantity, buyer_name)

func _create_listing(item_type: Item, seller_name: String) -> Listing:
	var cache_key := "%s:%d" % [seller_name, item_type.get_instance_id()]
	if _cached_listings.has(cache_key):
		var cached_listing := _cached_listings[cache_key] as Listing
		cached_listing.quantity = int(_cached_max_quantities[cache_key])
		cached_listing.pending_buyer_name = ""
		cached_listing.pending_quantity = 0
		return cached_listing

	var listing: Listing
	if item_type is Listing:
		listing = item_type.duplicate(true) as Listing
		if listing == null:
			push_error("SiteInventory could not duplicate a Listing resource.")
			return null
	else:
		listing = Listing.from_item(item_type)
	listing.pending_buyer_name = ""
	listing.pending_quantity = 0
	_cached_listings[cache_key] = listing
	_cached_max_quantities[cache_key] = listing.quantity
	return listing

func _has_item_type(items: Array, candidate: Item) -> bool:
	var candidate_name := candidate.item_name.strip_edges().to_lower()
	for item: Item in items:
		if item == candidate:
			return true
		if not candidate_name.is_empty() \
		and item.item_name.strip_edges().to_lower() == candidate_name:
			return true
	return false
