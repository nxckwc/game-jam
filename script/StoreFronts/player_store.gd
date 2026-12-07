class_name PlayerStore
extends Control

const LISTING_CARD_SCENE: PackedScene = preload("res://scene/webpages/listing_card.tscn")

@export_range(0.0, 100.0, 0.1) var x_percent: float = 15.0
@export_range(0.0, 100.0, 0.1) var y_percent: float = 25.0

@onready var balance_label: Label = $Page/ShopSign/Header/Wallet/BalanceLabel
@onready var owned_grid: GridContainer = $Page/InventoryScroll/Sections/OwnedSection/OwnedGrid
@onready var owned_empty_label: Label = $Page/InventoryScroll/Sections/OwnedSection/OwnedEmptyLabel
@onready var listed_grid: GridContainer = $Page/InventoryScroll/Sections/ListedSection/ListedGrid
@onready var listed_empty_label: Label = $Page/InventoryScroll/Sections/ListedSection/ListedEmptyLabel

var _price_tiers: Array[Dictionary] = []
var _listed_cards: Dictionary = {}

func _ready() -> void:
	if not _validate_price_steps():
		return

	_price_tiers = [
		{"label": "-%s%%" % String.num(y_percent), "adjustment_percent": -y_percent},
		{"label": "-%s%%" % String.num(x_percent), "adjustment_percent": -x_percent},
		{"label": "Base", "adjustment_percent": 0.0},
		{"label": "+%s%%" % String.num(x_percent), "adjustment_percent": x_percent},
		{"label": "+%s%%" % String.num(y_percent), "adjustment_percent": y_percent},
	]

	var inventory: PlayerInventoryService = PlayerInventory
	inventory.owned_items_changed.connect(_refresh_owned_items)
	inventory.item_listed.connect(_on_item_listed)
	inventory.item_purchased.connect(_on_item_purchased)
	inventory.item_removed.connect(_on_item_removed)

	var buyer := inventory.get_node_or_null("Buyer") as Buyer
	if buyer == null:
		push_error("PlayerStore requires the PlayerInventory buyer.")
		return
	buyer.purchase_warning.connect(_on_purchase_warning)

	if not PlayerStats.money_changed.is_connected(_update_balance):
		PlayerStats.money_changed.connect(_update_balance)
	_update_balance()
	_refresh_owned_items()
	for item: Listing in inventory.get_listed_items():
		_add_listed_card(item)

func _validate_price_steps() -> bool:
	if not is_finite(x_percent) or not is_finite(y_percent) \
	or x_percent < 0.0 or y_percent <= x_percent:
		push_error("PlayerStore requires non-negative X and Y greater than X.")
		return false
	return true

func _refresh_owned_items() -> void:
	for child in owned_grid.get_children():
		owned_grid.remove_child(child)
		child.queue_free()

	var owned_items := PlayerInventory.get_owned_items()
	owned_empty_label.visible = owned_items.is_empty()
	for item: Listing in owned_items:
		var card := LISTING_CARD_SCENE.instantiate() as ListingCard
		if card == null:
			push_error("PlayerStore could not instantiate an owned item card.")
			continue

		var item_price_tiers: Array[Dictionary] = []
		for tier: Dictionary in _price_tiers:
			var item_tier := tier.duplicate()
			item_tier["price"] = PlayerInventory.get_asking_price(
				item,
				float(tier.adjustment_percent)
			)
			item_price_tiers.append(item_tier)
		card.configure_for_player_inventory(item, item_price_tiers)
		card.resale_price_selected.connect(_on_resale_price_selected)
		owned_grid.add_child(card)

func _add_listed_card(item: Listing) -> void:
	if _listed_cards.has(item):
		return

	var card := LISTING_CARD_SCENE.instantiate() as ListingCard
	if card == null:
		push_error("PlayerStore could not instantiate a listing card.")
		return

	card.configure_as_player_listing()
	card.item_texture = item.item_texture
	card.item_name = item.item_name
	card.item_price = item.current_price
	card.stock = item.quantity
	card.seller_name = "You"
	card.description = item.item_description
	card.condition = _condition_from_quality(item.item_quality)
	listed_grid.add_child(card)
	_listed_cards[item] = card
	_update_listed_empty_state()

func _on_resale_price_selected(item: Listing, adjustment_percent: float) -> void:
	PlayerInventory.list_owned_item(item, adjustment_percent)

func _on_item_listed(item: Item) -> void:
	var listing := item as Listing
	if listing == null:
		return

	_add_listed_card(listing)

func _on_item_purchased(item: Listing, _quantity: int, buyer_name: String) -> void:
	var card := _listed_cards.get(item) as ListingCard
	if card == null:
		return

	if buyer_name == "Player":
		card.update_buyer_warning_quantity(item.pending_quantity)
	else:
		card.clear_buyer_warning()
	card.item_price = item.current_price
	card.stock = item.quantity

func _on_item_removed(item: Item, _buyer_name: String) -> void:
	var listing := item as Listing
	var card := _listed_cards.get(listing) as ListingCard
	if card == null:
		return

	_listed_cards.erase(listing)
	listed_grid.remove_child(card)
	card.queue_free()
	_update_listed_empty_state()

func _on_purchase_warning(
	item: Listing,
	buyer_name: String,
	quantity: int,
	countdown: float
) -> void:
	var card := _listed_cards.get(item) as ListingCard
	if card != null:
		card.show_buyer_warning(buyer_name, quantity, countdown)

func _update_listed_empty_state() -> void:
	listed_empty_label.visible = _listed_cards.is_empty()

func _update_balance() -> void:
	balance_label.text = "$" + String.num(PlayerStats.Money, 2)

func _condition_from_quality(quality: Item.ItemQuality) -> ListingCard.Condition:
	match quality:
		Item.ItemQuality.MINT:
			return ListingCard.Condition.NEW
		Item.ItemQuality.GOOD:
			return ListingCard.Condition.GOOD
		Item.ItemQuality.FAIR:
			return ListingCard.Condition.FAIR
		Item.ItemQuality.POOR:
			return ListingCard.Condition.POOR
	return ListingCard.Condition.GOOD
