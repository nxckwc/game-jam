extends Store

var _balance_label: Label

func _ready() -> void:
	super._ready()
	if site_inventory == null:
		return
	if site_inventory.item_pool.is_empty():
		site_inventory.item_pool = _create_demo_item_pool()

	var target_listing_count := mini(3, site_inventory.item_pool.size())
	while site_inventory.get_listed_items().size() < target_listing_count:
		if not site_inventory.list_random_available_item("Restocker"):
			break

	var balance_label := find_child("BalanceLabel", true, false) as Label
	if balance_label == null:
		push_error("DeniDemoStore requires a BalanceLabel node.")
		return
	_balance_label = balance_label
	if not PlayerStats.money_changed.is_connected(_update_balance):
		PlayerStats.money_changed.connect(_update_balance)
	_update_balance()

func _update_balance() -> void:
	_balance_label.text = "$%.2f" % PlayerStats.Money

func _create_demo_item_pool() -> Array[Item]:
	var items: Array[Item] = []
	items.append(_make_demo_listing(
		"Copper Pocket Watch",
		"A small brass watch with a few honest scratches.",
		Item.ItemCategory.ANTIQUE,
		Item.ItemQuality.GOOD,
		125,
		3,
		15.0
	))
	items.append(_make_demo_listing(
		"Porcelain Tea Set",
		"Six cups, six saucers, and one slightly chipped teapot.",
		Item.ItemCategory.COLLECTIBLES,
		Item.ItemQuality.FAIR,
		80,
		4,
		0.0
	))
	items.append(_make_demo_listing(
		"Vintage Field Radio",
		"Still crackles to life if you turn the dial just right.",
		Item.ItemCategory.ELECTRONICS,
		Item.ItemQuality.POOR,
		210,
		2,
		25.0
	))
	return items

func _make_demo_listing(
	item_name: String,
	description: String,
	category: int,
	quality: int,
	base_value: int,
	quantity: int,
	discount_percent: float
) -> Listing:
	var listing := Listing.new()
	listing.item_name = item_name
	listing.item_description = description
	listing.item_category = category
	listing.item_quality = quality
	listing.item_base_value = base_value
	listing.quantity = quantity
	listing.deal_discount_percent = discount_percent
	return listing
