class_name Buyer
extends Node

signal purchase_warning(item: Listing, buyer_name: String, quantity: int, countdown: float)
signal purchase_requested(item: Listing, quantity: int, buyer_name: String)

@export_range(1, 15, 1) var bot_count: int = 1
@export_range(0.1, 3600.0, 0.1) var base_warning_time: float = 5.0
@export_range(0.0, 50.0, 0.1) var warning_variation_percent: float = 5.0

var purchase_one_at_a_time: bool = false
var _listed_listings: Array[Listing] = []
var _bot_timers: Array[Timer] = []
var _pending_listings: Array[Listing] = []

func _ready() -> void:
	_create_bot_timers()

func _create_bot_timers() -> void:
	for bot_index in range(bot_count):
		var timer := Timer.new()
		timer.one_shot = true
		timer.timeout.connect(_on_purchase_timer_timeout.bind(bot_index))
		add_child(timer)
		_bot_timers.append(timer)
		_pending_listings.append(null)
		var initial_delay := _get_random_warning_time()
		if bot_index > 0:
			initial_delay = randf_range(0.1, initial_delay)
		_schedule_bot_timer(bot_index, initial_delay)

func request_purchase(listing: Listing, quantity: int, buyer_name: String) -> void:
	purchase_requested.emit(listing, quantity, buyer_name)

func on_item_listed(item: Item) -> void:
	var listing := item as Listing
	if listing != null and not _listed_listings.has(listing):
		_listed_listings.append(listing)

func on_item_removed(item: Item, _buyer_name: String) -> void:
	var listing := item as Listing
	if listing == null:
		return

	_listed_listings.erase(listing)
	for bot_index in range(_pending_listings.size()):
		if _pending_listings[bot_index] == listing:
			_cancel_pending_purchase(bot_index)

func on_item_purchased(listing: Listing, _quantity: int, buyer_name: String) -> void:
	if buyer_name != "Player":
		return
	if _pending_listings.has(listing):
		listing.pending_quantity = mini(listing.pending_quantity, listing.quantity)

func _on_purchase_timer_timeout(bot_index: int) -> void:
	var pending_listing := _pending_listings[bot_index]
	if pending_listing != null:
		var pending_purchase_quantity := mini(pending_listing.pending_quantity, pending_listing.quantity)
		_pending_listings[bot_index] = null
		_clear_pending_purchase(pending_listing)
		if pending_purchase_quantity > 0:
			request_purchase(pending_listing, pending_purchase_quantity, _get_buyer_name(bot_index))
		_schedule_bot_timer(bot_index, _get_random_warning_time())
		return

	var eligible_listings: Array[Listing] = []
	for listing: Listing in _listed_listings:
		if listing.quantity > 0 and not _is_listing_pending(listing):
			eligible_listings.append(listing)
	if eligible_listings.is_empty():
		_schedule_bot_timer(bot_index, _get_random_warning_time())
		return

	var listing: Listing = eligible_listings.pick_random()
	var purchase_quantity := 1 if purchase_one_at_a_time else randi_range(1, listing.quantity)
	var warning_duration := _get_random_warning_time()
	_pending_listings[bot_index] = listing
	listing.pending_buyer_name = _get_buyer_name(bot_index)
	listing.pending_quantity = purchase_quantity
	purchase_warning.emit(listing, listing.pending_buyer_name, purchase_quantity, warning_duration)
	_schedule_bot_timer(bot_index, warning_duration)

func _is_listing_pending(listing: Listing) -> bool:
	return _pending_listings.has(listing)

func _cancel_pending_purchase(bot_index: int) -> void:
	var listing := _pending_listings[bot_index]
	_pending_listings[bot_index] = null
	if listing != null:
		_clear_pending_purchase(listing)
	_schedule_bot_timer(bot_index, _get_random_warning_time())

func _clear_pending_purchase(listing: Listing) -> void:
	listing.pending_buyer_name = ""
	listing.pending_quantity = 0

func _schedule_bot_timer(bot_index: int, delay: float) -> void:
	if bot_index < _bot_timers.size():
		_bot_timers[bot_index].start(delay)

func _get_random_warning_time() -> float:
	var variation_seconds := base_warning_time * warning_variation_percent / 100.0
	var minimum_delay := base_warning_time - variation_seconds
	var maximum_delay := base_warning_time + variation_seconds
	return randf_range(minimum_delay, maximum_delay)

func _get_buyer_name(bot_index: int) -> String:
	return "Buyer %02d" % (bot_index + 1)
