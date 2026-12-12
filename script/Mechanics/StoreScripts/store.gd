class_name Store
extends Control

@export var listing_card_scene: PackedScene = preload("res://scene/webpages/listing_card.tscn")
@export var site_id: StringName

var site_inventory: SiteInventory
var _balance_label: Label
var _listing_grid: GridContainer
var _market_manager: MarketManagerService
var _cards_by_listing: Dictionary = {}
var _listings_by_card: Dictionary = {}

func _ready() -> void:
	_market_manager = GameManagerScene.get_market_manager()
	_balance_label = find_child("BalanceLabel", true, false) as Label
	if _balance_label != null:
		if not PlayerStats.money_changed.is_connected(_update_balance):
			PlayerStats.money_changed.connect(_update_balance)
		_update_balance()

	site_inventory = find_child("SiteInventory", true, false) as SiteInventory
	_listing_grid = find_child("ListingGrid", true, false) as GridContainer
	if site_inventory == null:
		push_error("Store requires a SiteInventory node.")
		return
	if _listing_grid == null:
		push_error("Store requires a ListingGrid node.")
		return

	site_inventory.item_listed.connect(_on_item_listed)
	site_inventory.item_removed.connect(_on_item_removed)
	site_inventory.item_purchased.connect(_on_item_purchased)
	_market_manager.modifier_started.connect(_on_market_modifier_changed)
	_market_manager.modifier_ended.connect(_on_market_modifier_changed)
	var buyer := site_inventory.get_node_or_null("Buyer") as Buyer
	if buyer == null:
		push_error("Store requires a Buyer child under SiteInventory.")
		return
	buyer.purchase_warning.connect(_on_purchase_warning)
	for listing: Listing in site_inventory.get_listed_items():
		_add_listing_card(listing)

func _update_balance() -> void:
	if _balance_label != null:
		_balance_label.text = _format_balance(PlayerStats.Money)

func _format_balance(amount: float) -> String:
	return "$%.2f" % amount

func _on_item_listed(item: Item) -> void:
	if item is Listing:
		_add_listing_card(item as Listing)

func _on_item_removed(item: Item, _buyer_name: String) -> void:
	var listing := item as Listing
	if listing == null or not _cards_by_listing.has(listing):
		return

	var card := _cards_by_listing.get(listing) as ListingCard
	if card == null:
		return
	card.mark_sold()

func _on_item_purchased(listing: Listing, _quantity: int, buyer_name: String) -> void:
	var card := _cards_by_listing.get(listing) as ListingCard
	if card != null:
		if buyer_name == "Player":
			card.update_buyer_warning_quantity(listing.pending_quantity)
		else:
			card.clear_buyer_warning()
		card.stock = listing.quantity

func _on_purchase_warning(
	listing: Listing,
	buyer_name: String,
	quantity: int,
	countdown: float
) -> void:
	var card := _cards_by_listing.get(listing) as ListingCard
	if card != null:
		card.show_buyer_warning(buyer_name, quantity, countdown)

func _on_market_modifier_changed(_id: StringName, _modifier: Modifier) -> void:
	for listing: Listing in site_inventory.get_listed_items():
		_add_listing_card(listing)

func _add_listing_card(listing: Listing) -> void:
	var card := _cards_by_listing.get(listing) as ListingCard
	var is_new_card := card == null
	if is_new_card:
		card = listing_card_scene.instantiate() as ListingCard
		if card == null:
			push_error("Store could not instantiate the listing card scene.")
			return

	card.item_name = listing.item_name
	card.item_texture = listing.item_texture
	card.item_price = listing.current_price
	card.old_price = listing.display_old_price
	if card.old_price <= 0.0 and listing.deal_discount_percent > 0.0:
		card.old_price = float(_market_manager.get_price(listing))
	card.stock = listing.quantity
	card.badge_text = listing.badge_text
	if card.badge_text.is_empty() and listing.deal_discount_percent > 0.0:
		card.badge_text = "-%s%%" % String.num(listing.deal_discount_percent)
	card.base_rotation = listing.base_rotation
	card.seller_name = listing.seller_name if not listing.seller_name.is_empty() else "Marketplace"
	card.description = listing.item_description
	match listing.storefront_condition:
		Listing.StorefrontCondition.NEW:
			card.condition = ListingCard.Condition.NEW
		Listing.StorefrontCondition.LIKE_NEW:
			card.condition = ListingCard.Condition.LIKE_NEW
		Listing.StorefrontCondition.GOOD:
			card.condition = ListingCard.Condition.GOOD
		Listing.StorefrontCondition.FAIR:
			card.condition = ListingCard.Condition.FAIR
		Listing.StorefrontCondition.POOR:
			card.condition = ListingCard.Condition.POOR
		_:
			card.condition = ListingCard.condition_from_quality(listing.item_quality)

	if is_new_card:
		card.buy_pressed.connect(_on_buy_pressed)
		_listing_grid.add_child(card)
		_cards_by_listing[listing] = card
		_listings_by_card[card] = listing
	else:
		card.mark_available()

func _on_buy_pressed(panel: PanelContainer) -> void:
	var card := panel as ListingCard
	if card == null or card.sold:
		return

	var listing := _listings_by_card.get(card) as Listing
	if listing == null or listing.quantity < 1:
		SFX.play(&"shop_sold_out")
		card.shake()
		return

	var price := listing.current_price

	if not is_finite(price) or price < 0.0:
		push_error("Store cannot sell an item with an invalid price.")
		SFX.play(&"ui_error")
		card.shake()
		return

	if not GameManagerScene.try_remove_money(price):
		SFX.play(&"ui_error")
		card.shake()
		return

	if not site_inventory.purchase_item(listing, 1, "Player"):
		PlayerStats.Money += price
		SFX.play(&"ui_error")
		card.shake()
		return

	if not PlayerInventory.add_purchased_item(listing, price):
		push_error("Store could not transfer the purchased item to the player inventory.")
		return

	SFX.play(&"shop_purchase")
