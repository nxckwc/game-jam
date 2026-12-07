class_name PlayerInventoryService
extends SiteInventory

signal owned_items_changed

var _owned_items: Array[Listing] = []

func _ready() -> void:
	restocking_enabled = false
	super._ready()
	if not item_purchased.is_connected(_on_listing_purchased):
		item_purchased.connect(_on_listing_purchased)

func get_owned_items() -> Array[Listing]:
	return _owned_items.duplicate()

func add_purchased_item(source_item: Item, unit_purchase_price: float) -> bool:
	if source_item == null or not is_finite(unit_purchase_price) or unit_purchase_price < 0.0:
		push_error("Player inventory requires a valid item and a non-negative purchase price.")
		return false

	var owned_item := Listing.from_item(source_item)
	owned_item.purchase_price = _round_currency(unit_purchase_price)
	owned_item.quantity = 1

	for existing_item: Listing in _owned_items:
		if _can_stack(existing_item, owned_item):
			existing_item.quantity += 1
			owned_items_changed.emit()
			return true

	_owned_items.append(owned_item)
	owned_items_changed.emit()
	return true

func get_asking_price(item: Listing, adjustment_percent: float) -> float:
	if item == null or not is_finite(adjustment_percent):
		push_error("Cannot calculate a player listing price from invalid input.")
		return -1.0

	var multiplier := 1.0 + adjustment_percent / 100.0
	return _round_currency(maxf(0.0, item.purchase_price * multiplier))

func list_owned_item(item: Listing, adjustment_percent: float) -> bool:
	if item == null or not _owned_items.has(item):
		push_warning("Cannot list an item that is not in player inventory.")
		return false

	var price := get_asking_price(item, adjustment_percent)
	if price < 0.0:
		return false

	item.has_asking_price = true
	item.asking_price = price
	if not list_item(item):
		item.has_asking_price = false
		item.asking_price = 0.0
		return false

	_owned_items.erase(item)
	owned_items_changed.emit()
	return true

func _on_listing_purchased(item: Listing, quantity: int, buyer_name: String) -> void:
	if buyer_name == "Player":
		return

	var payout := _round_currency(item.current_price * quantity)
	if not is_finite(payout) or payout < 0.0:
		push_error("Player listing generated an invalid sale payout.")
		return

	PlayerStats.Money += payout

func _can_stack(left: Listing, right: Listing) -> bool:
	return left.item_name == right.item_name \
		and left.item_description == right.item_description \
		and left.item_texture == right.item_texture \
		and left.item_category == right.item_category \
		and left.item_quality == right.item_quality \
		and is_equal_approx(left.purchase_price, right.purchase_price)

func _round_currency(value: float) -> float:
	return roundf(value * 100.0) / 100.0
