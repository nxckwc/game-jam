class_name PlayerInventoryService
extends SiteInventory

signal owned_items_changed

var _owned_items: Array[Listing] = []

func _ready() -> void:
	restocking_enabled = false
	super._ready()
	var buyer := get_node_or_null("Buyer") as Buyer
	if buyer == null:
		push_error("Player inventory requires a Buyer child.")
		return
	buyer.purchase_one_at_a_time = true
	if not item_purchased.is_connected(_on_listing_purchased):
		item_purchased.connect(_on_listing_purchased)
	if not PlayerStats.item_rewarded.is_connected(_on_item_rewarded):
		PlayerStats.item_rewarded.connect(_on_item_rewarded)
	for reward in PlayerStats.take_pending_item_rewards():
		_on_item_rewarded(reward.item, reward.quantity, reward.source)

func _on_item_rewarded(item: Item, quantity: int, _source: StringName) -> void:
	for i in range(quantity):
		add_purchased_item(item, 0.0)

func get_owned_items() -> Array[Listing]:
	return _owned_items.duplicate()

func grant_item(source_item: Item, quantity: int = 1, unit_purchase_price: float = 0.0) -> bool:
	if source_item == null \
	or quantity < 1 \
	or not is_finite(unit_purchase_price) \
	or unit_purchase_price < 0.0:
		push_error("Player inventory requires a valid item, positive quantity, and non-negative unit price.")
		return false

	var owned_item := Listing.from_item(source_item)
	owned_item.purchase_price = _round_currency(unit_purchase_price)
	owned_item.quantity = quantity

	for existing_item: Listing in _owned_items:
		if _can_stack(existing_item, owned_item):
			existing_item.quantity += quantity
			owned_items_changed.emit()
			return true

	_owned_items.append(owned_item)
	owned_items_changed.emit()
	return true

func add_purchased_item(source_item: Item, unit_purchase_price: float) -> bool:
	return grant_item(source_item, 1, unit_purchase_price)

func get_asking_price(item: Listing, adjustment_percent: float) -> float:
	if item == null or not is_finite(adjustment_percent):
		push_error("Cannot calculate a player listing price from invalid input.")
		return -1.0

	var base_price := item.purchase_price

	if base_price <= 0.0:
		base_price = float(item.item_base_value)

	var multiplier := 1.0 + adjustment_percent / 100.0
	return _round_currency(maxf(0.0, base_price * multiplier))
	
func list_owned_item(item: Listing, adjustment_percent: float) -> bool:
	if item == null or not _owned_items.has(item):
		push_warning("Cannot list an item that is not in player inventory.")
		return false
	if item.quantity < 1:
		push_warning("Cannot list an item with no remaining quantity.")
		return false

	var price := get_asking_price(item, adjustment_percent)
	if price < 0.0:
		return false

	var existing_listing := _find_matching_listing(item, price)
	if existing_listing != null:
		existing_listing.quantity += 1
		item_stock_changed.emit(existing_listing)
	else:
		var listing := item.duplicate(true) as Listing
		if listing == null:
			push_error("Player inventory could not duplicate an owned item for listing.")
			return false
		listing.quantity = 1
		listing.has_asking_price = true
		listing.asking_price = price
		listing.pending_buyer_name = ""
		listing.pending_quantity = 0
		if not list_item(listing):
			return false

	item.quantity -= 1
	if item.quantity == 0:
		_owned_items.erase(item)
	owned_items_changed.emit()
	return true

func _find_matching_listing(item: Item, price: float) -> Listing:
	for listing: Listing in get_listed_items():
		if _same_item(listing, item) and is_equal_approx(listing.current_price, price):
			return listing
	return null

func _on_listing_purchased(item: Listing, quantity: int, buyer_name: String) -> void:
	if buyer_name == "Player":
		return

	var payout := _round_currency(item.current_price * quantity)
	if not is_finite(payout) or payout < 0.0:
		push_error("Player listing generated an invalid sale payout.")
		return

	PlayerStats.Money += payout

func _can_stack(left: Listing, right: Listing) -> bool:
	return _same_item(left, right) \
		and is_equal_approx(left.purchase_price, right.purchase_price)

func _same_item(left: Item, right: Item) -> bool:
	return left.item_name == right.item_name \
		and left.item_description == right.item_description \
		and left.item_texture == right.item_texture \
		and left.item_category == right.item_category \
		and left.item_quality == right.item_quality

func _round_currency(value: float) -> float:
	return roundf(value * 100.0) / 100.0
