extends Control

const LISTING_CARD_SCENE: PackedScene = preload("res://scene/listing_card.tscn")
const MARQUEE_CHUNK := "   !!! MEGA CLEARANCE !!!   99% OFF EVERYTHING !!!   NO REFUNDS* !!!   LIMITED TIME ONLY !!!   ACT NOW !!!   YOUR NEIGHBOURS ALREADY BOUGHT !!!   "
const TESTIMONIALS := [
	"\"Best pants ever!!!\" - Definitely Real Person",
	"\"I bought 40 pants and my life changed.\" - Trusted Customer #1",
	"\"Arrived in 3 to 90 business days!\" - Totally Not A Bot",
	"\"My boss said I look 5 stars.\" - Karen (verified*)",
	"\"These pants cured my back pain!\" - Dr. Pant, PhD*",
	"\"10/10 would get scammed again.\" - Honest Harry",
]

var balance: float = 999.0
var time_left: float = 299.0

var _t := 0.0
var _viewer_timer := 0.0
var _testimonial_timer := 0.0
var _testimonial_index := 0
var _stock_timer := 0.0
var _listing_cards: Dictionary = {}
var _default_item_texture: Texture2D
var _pending_manual_purchases: Dictionary = {}
var _pending_purchase_total: float = 0.0

@onready var balance_label: Label = find_child("BalanceLabel", true, false)
@onready var grid: GridContainer = get_node_or_null("MarginContainer/MainLayout/ListingScroll/ScrollMargin/ListingGrid") as GridContainer
@onready var site_name: Label = find_child("SiteName", true, false)
@onready var marquee: Label = find_child("MarqueeLabel", true, false)
@onready var countdown: Label = find_child("CountdownLabel", true, false)
@onready var viewers: Label = find_child("ViewersLabel", true, false)
@onready var testimonial: Label = find_child("TestimonialLabel", true, false)
@onready var site_inventory: SiteInventory = get_node_or_null("SiteInventory") as SiteInventory
@onready var seller: Seller = get_node_or_null("SiteInventory/Seller") as Seller
@onready var buyer: Buyer = get_node_or_null("SiteInventory/Buyer") as Buyer

func _ready() -> void:
	randomize()
	_default_item_texture = _create_default_item_texture()
	marquee.text = MARQUEE_CHUNK.repeat(6)   # two identical halves for a seamless loop
	_update_balance()
	if grid == null:
		push_error("Costco requires ListingGrid at MarginContainer/MainLayout/ListingScroll/ScrollMargin/ListingGrid.")
		return
	for card in grid.get_children():
		if card.has_signal("buy_pressed"):
			card.buy_pressed.connect(_on_buy_pressed)

	if site_inventory == null or seller == null or buyer == null:
		push_error("Costco requires child nodes named SiteInventory, Seller, and Buyer.")
		return

	seller.listing_requested.connect(site_inventory.list_random_available_item)
	buyer.purchase_requested.connect(site_inventory.remove_item)
	site_inventory.item_listed.connect(buyer.on_item_listed)
	site_inventory.item_removed.connect(buyer.on_item_removed)
	site_inventory.item_listed.connect(_on_item_listed)
	site_inventory.item_removed.connect(_on_item_removed)
	site_inventory.removal_result.connect(_on_removal_result)
	for item: Item in site_inventory.get_listed_items():
		var seller_name := site_inventory.get_seller_name(item)
		buyer.on_item_listed(item, seller_name)
		_on_item_listed(item, seller_name)
	seller.start_selling()

func _process(delta: float) -> void:
	_t += delta

	# Scrolling marquee.
	var half := marquee.get_minimum_size().x / 2.0
	marquee.position.x -= 140.0 * delta
	if marquee.position.x <= -half:
		marquee.position.x += half

	# Rainbow title.
	site_name.add_theme_color_override("font_color", Color.from_hsv(fmod(_t * 0.4, 1.0), 0.85, 1.0))

	# Fake countdown that never really ends.
	time_left -= delta
	if time_left <= 0.0:
		time_left = 299.0
	var mins := floori(time_left / 60.0)
	var secs := floori(fmod(time_left, 60.0))
	countdown.text = "SALE ENDS IN %02d:%02d" % [mins, secs]
	countdown.modulate.a = 0.55 + 0.45 * absf(sin(_t * 4.0))

	# Fake viewer count.
	_viewer_timer -= delta
	if _viewer_timer <= 0.0:
		_viewer_timer = randf_range(0.8, 2.0)
		var n := randi_range(1100, 4999)
		viewers.text = "%d,%03d PEOPLE VIEWING THIS RIGHT NOW!!!" % [n / 1000, n % 1000]

	# Rotating testimonials.
	_testimonial_timer -= delta
	if _testimonial_timer <= 0.0:
		_testimonial_timer = 3.5
		testimonial.text = TESTIMONIALS[_testimonial_index]
		_testimonial_index = (_testimonial_index + 1) % TESTIMONIALS.size()

	# Fake urgency: stock mysteriously drops.
	_stock_timer -= delta
	if _stock_timer <= 0.0:
		_stock_timer = 4.0
		var candidates: Array = []
		for card in grid.get_children():
			if "stock" in card and not card.sold and card.stock > 1:
				candidates.append(card)
		if candidates.size() > 0:
			var pick = candidates[randi() % candidates.size()]
			pick.stock -= 1

func _on_buy_pressed(card: PanelContainer, item: Item = null) -> void:
	if card.get("sold"):
		return
	var item_price: float = card.get("item_price")
	if item_price > balance - _pending_purchase_total:
		card.call("shake")
		return

	if item == null:
		balance -= item_price
		card.call("mark_sold")
	else:
		if _pending_manual_purchases.has(item):
			return
		_pending_manual_purchases[item] = item_price
		_pending_purchase_total += item_price
		buyer.request_purchase(item, "Player")
		return

	_update_balance()

func _on_item_listed(item: Item, seller_name: String) -> void:
	if _listing_cards.has(item):
		return

	var card := LISTING_CARD_SCENE.instantiate() as PanelContainer
	if card == null:
		push_error("The listing card scene root must be a PanelContainer.")
		return

	card.set("item_texture", _default_item_texture)
	card.set("item_name", item.item_name)
	card.set("item_price", MarketManager.get_price(item))
	card.set("stock", 1)
	card.set("seller_name", seller_name)
	card.set("condition", _condition_for_quality(item.item_quality))
	card.set("description", item.item_description)
	card.connect("buy_pressed", _on_buy_pressed.bind(item))
	grid.add_child(card)
	_listing_cards[item] = card

func _on_item_removed(item: Item, _buyer_name: String) -> void:
	if not _listing_cards.has(item):
		return

	var card: PanelContainer = _listing_cards[item]
	_listing_cards.erase(item)
	card.queue_free()

func _on_removal_result(item: Item, buyer_name: String, succeeded: bool) -> void:
	if buyer_name != "Player":
		return
	if not _pending_manual_purchases.has(item):
		return

	var purchase_price: float = _pending_manual_purchases[item]
	_pending_manual_purchases.erase(item)
	_pending_purchase_total -= purchase_price
	if succeeded:
		balance -= purchase_price
		_update_balance()

func _condition_for_quality(quality: Item.ItemQuality) -> int:
	match quality:
		Item.ItemQuality.MINT:
			return 0
		Item.ItemQuality.GOOD:
			return 2
		Item.ItemQuality.FAIR:
			return 3
		Item.ItemQuality.POOR:
			return 4
	return 2

func _create_default_item_texture() -> Texture2D:
	var image := Image.create(233, 233, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	return ImageTexture.create_from_image(image)

func _update_balance() -> void:
	balance_label.text = String.num(balance)
