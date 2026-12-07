class_name Costco
extends Control

const MARQUEE_CHUNK := "   !!! MEGA CLEARANCE !!!   99% OFF EVERYTHING !!!   NO REFUNDS* !!!   LIMITED TIME ONLY !!!   ACT NOW !!!   YOUR NEIGHBOURS ALREADY BOUGHT !!!   "
const TESTIMONIALS := [
	"\"Best pants ever!!!\" - Definitely Real Person",
	"\"I bought 40 pants and my life changed.\" - Trusted Customer #1",
	"\"Arrived in 3 to 90 business days!\" - Totally Not A Bot",
	"\"My boss said I look 5 stars.\" - Karen (verified*)",
	"\"These pants cured my back pain!\" - Dr. Pant, PhD*",
	"\"10/10 would get scammed again.\" - Honest Harry",
]

var balance: float:
	get:
		return PlayerStats.Money
var time_left: float = 299.0

var _t := 0.0
var _viewer_timer := 0.0
var _testimonial_timer := 0.0
var _testimonial_index := 0
var _stock_timer := 0.0

@onready var balance_label: Label = find_child("BalanceLabel", true, false)
@onready var grid: GridContainer = find_child("ListingGrid", true, false)
@onready var site_name: Label = find_child("SiteName", true, false)
@onready var marquee: Label = find_child("MarqueeLabel", true, false)
@onready var countdown: Label = find_child("CountdownLabel", true, false)
@onready var viewers: Label = find_child("ViewersLabel", true, false)
@onready var testimonial: Label = find_child("TestimonialLabel", true, false)

func _ready() -> void:
	randomize()
	if not PlayerStats.money_changed.is_connected(_update_balance):
		PlayerStats.money_changed.connect(_update_balance)
	marquee.text = MARQUEE_CHUNK.repeat(6)   # two identical halves for a seamless loop
	_update_balance()
	for card in grid.get_children():
		if card.has_signal("buy_pressed"):
			card.buy_pressed.connect(_on_buy_pressed)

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

func _on_buy_pressed(panel: PanelContainer) -> void:
	var card := panel as ListingCard
	if card == null:
		push_error("Mega Dealz cannot purchase an invalid listing card.")
		return
	if card.sold:
		return
	if not GameManager.try_remove_money(card.item_price):
		card.shake()
		return
	if not PlayerInventory.add_purchased_item(_item_from_card(card), card.item_price):
		PlayerStats.Money += card.item_price
		push_error("Store could not transfer the purchased item to the player inventory.")
		card.shake()
		return
	card.mark_sold()
	_update_balance()

func _item_from_card(card: ListingCard) -> Item:
	var item := Item.new()
	item.item_name = card.item_name
	item.item_description = card.description
	item.item_texture = card.item_texture
	item.item_base_value = int(roundf(card.old_price if card.old_price > 0.0 else card.item_price))
	match card.condition:
		ListingCard.Condition.NEW, ListingCard.Condition.LIKE_NEW:
			item.item_quality = Item.ItemQuality.MINT
		ListingCard.Condition.GOOD:
			item.item_quality = Item.ItemQuality.GOOD
		ListingCard.Condition.FAIR:
			item.item_quality = Item.ItemQuality.FAIR
		ListingCard.Condition.POOR:
			item.item_quality = Item.ItemQuality.POOR
	return item

func _update_balance() -> void:
	balance_label.text = String.num(balance)
