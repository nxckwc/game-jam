class_name SiteInventory
extends Node

signal item_listed(item: Item)
signal item_removed(item: Item, buyer_name: String)
signal item_purchased(item: Listing, quantity: int, buyer_name: String)
signal item_stock_changed(item: Listing)

@export var item_pool: Array[Item] = []
@export var restocking_enabled: bool = true

var _active_listings: Array[Listing] = []
var _source_item_by_listing: Dictionary = {}
var _listing_cache_by_source: Dictionary = {}
var _max_quantity_by_source: Dictionary = {}
var _restocker: Restocker
var _buyer: Buyer

func _ready() -> void:
	_setup_buyer()
	if restocking_enabled:
		_setup_restocker()
		_on_restock_requested()

func list_random_available_item() -> bool:
	if _restocker == null:
		push_error("Cannot restock items when restocking is disabled.")
		return false

	var available_items := _get_available_items()
	if available_items.is_empty():
		return false

	var source_item: Item = available_items.pick_random()
	var listing := _create_listing(source_item)
	if listing == null:
		return false

	listing.quantity = _restocker.get_random_restock_quantity()
	_active_listings.append(listing)
	_source_item_by_listing[listing] = source_item
	item_listed.emit(listing)
	return true

func list_item(listing: Listing) -> bool:
	if listing == null or listing.quantity < 1 or _active_listings.has(listing):
		push_warning("Cannot list an invalid or already listed item.")
		return false

	_active_listings.append(listing)
	item_listed.emit(listing)
	return true

func _get_available_items() -> Array[Item]:
	var available_items: Array[Item] = []
	var listed_source_items: Array = _source_item_by_listing.values()

	for source_item: Item in item_pool:
		if source_item != null \
		and not _contains_item_type(listed_source_items, source_item) \
		and not _contains_item_type(available_items, source_item):
			available_items.append(source_item)
	return available_items

func remove_item(listing: Listing, buyer_name: String) -> bool:
	if listing == null or not _active_listings.has(listing):
		push_warning("Cannot remove an item that is not currently listed.")
		return false

	_active_listings.erase(listing)
	_source_item_by_listing.erase(listing)
	item_removed.emit(listing, buyer_name)
	return true

func purchase_item(item: Listing, quantity: int, buyer_name: String = "Player") -> bool:
	if item == null or not _active_listings.has(item):
		push_warning("Cannot purchase an item that is not currently listed.")
		return false
	if quantity < 1 or quantity > item.quantity:
		push_warning("Purchase quantity must be between 1 and the listing's available quantity.")
		return false

	item.quantity -= quantity
	item_purchased.emit(item, quantity, buyer_name)
	if item.quantity == 0:
		remove_item(item, buyer_name)
	return true

func get_listed_items() -> Array[Listing]:
	return _active_listings.duplicate()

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
	if _restocker == null:
		return

	var available_item_count := _get_available_items().size()
	if available_item_count == 0:
		return

	var batch_size := _restocker.get_restock_batch_size(available_item_count)
	for _index in range(batch_size):
		if not list_random_available_item():
			return

func _on_bot_purchase_requested(item: Listing, quantity: int, buyer_name: String) -> void:
	purchase_item(item, quantity, buyer_name)

func _create_listing(source_item: Item) -> Listing:
	if _listing_cache_by_source.has(source_item):
		var cached_listing := _listing_cache_by_source[source_item] as Listing
		cached_listing.quantity = int(_max_quantity_by_source[source_item])
		cached_listing.pending_buyer_name = ""
		cached_listing.pending_quantity = 0
		return cached_listing

	var listing: Listing
	if source_item is Listing:
		listing = source_item.duplicate(true) as Listing
		if listing == null:
			push_error("SiteInventory could not duplicate a Listing resource.")
			return null
	else:
		listing = Listing.from_item(source_item)
	listing.pending_buyer_name = ""
	listing.pending_quantity = 0
	_listing_cache_by_source[source_item] = listing
	_max_quantity_by_source[source_item] = listing.quantity
	return listing

func _contains_item_type(items: Array, candidate: Item) -> bool:
	var candidate_name := candidate.item_name.strip_edges().to_lower()
	for item: Item in items:
		if item == candidate:
			return true
		if not candidate_name.is_empty() \
		and item.item_name.strip_edges().to_lower() == candidate_name:
			return true
	return false
