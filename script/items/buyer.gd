class_name Buyer
extends Node

signal purchase_warning(item: Listing, buyer_name: String, quantity: int, countdown: float)
signal purchase_requested(item: Listing, quantity: int, buyer_name: String)

@export_range(1, 15, 1) var bot_count: int = 1
@export_range(0.1, 3600.0, 0.1) var base_warning_time: float = 5.0
@export_range(0.0, 50.0, 0.1) var warning_variation_percent: float = 5.0

var _listed_items: Array[Listing] = []
var _timers: Array[Timer] = []
var _pending_items: Array[Listing] = []
var _pending_quantities: Array[int] = []

func _ready() -> void:
	_start_bots()

func _start_bots() -> void:
	for index in range(bot_count):
		var timer := Timer.new()
		timer.one_shot = true
		timer.timeout.connect(_on_purchase_timer_timeout.bind(index))
		add_child(timer)
		_timers.append(timer)
		_pending_items.append(null)
		_pending_quantities.append(0)
		var initial_delay := _randomized_warning_time()
		if index > 0:
			initial_delay = randf_range(0.1, initial_delay)
		_schedule_bot(index, initial_delay)

func request_purchase(item: Listing, quantity: int, buyer_name: String) -> void:
	purchase_requested.emit(item, quantity, buyer_name)

func on_item_listed(item: Item, _seller_name: String) -> void:
	if item is Listing:
		var listing := item as Listing
		if not _listed_items.has(listing):
			_listed_items.append(listing)

func on_item_removed(item: Item, _buyer_name: String) -> void:
	_listed_items.erase(item)
	for index in range(_pending_items.size()):
		if _pending_items[index] == item:
			_cancel_pending_purchase(index)

func on_item_purchased(item: Listing, _quantity: int, buyer_name: String) -> void:
	if buyer_name != "Player":
		return
	for index in range(_pending_items.size()):
		if _pending_items[index] == item:
			_pending_quantities[index] = mini(_pending_quantities[index], item.quantity)
			item.pending_quantity = _pending_quantities[index]

func _on_purchase_timer_timeout(index: int) -> void:
	var pending_item := _pending_items[index]
	if pending_item != null:
		var quantity := mini(_pending_quantities[index], pending_item.quantity)
		_pending_items[index] = null
		_pending_quantities[index] = 0
		pending_item.pending_buyer_name = ""
		pending_item.pending_quantity = 0
		if quantity > 0:
			request_purchase(pending_item, quantity, _buyer_name(index))
		_schedule_bot(index, _randomized_warning_time())
		return

	var available_items: Array[Listing] = []
	for item: Listing in _listed_items:
		if item.quantity > 0 and not _is_pending(item):
			available_items.append(item)
	if available_items.is_empty():
		_schedule_bot(index, _randomized_warning_time())
		return

	var item: Listing = available_items.pick_random()
	var quantity := randi_range(1, item.quantity)
	var countdown := _randomized_warning_time()
	_pending_items[index] = item
	_pending_quantities[index] = quantity
	item.pending_buyer_name = _buyer_name(index)
	item.pending_quantity = quantity
	purchase_warning.emit(item, item.pending_buyer_name, quantity, countdown)
	_schedule_bot(index, countdown)

func _is_pending(item: Listing) -> bool:
	return _pending_items.has(item)

func _cancel_pending_purchase(index: int) -> void:
	var item := _pending_items[index]
	_pending_items[index] = null
	_pending_quantities[index] = 0
	if item != null:
		item.pending_buyer_name = ""
		item.pending_quantity = 0
	_schedule_bot(index, _randomized_warning_time())

func _schedule_bot(index: int, delay: float) -> void:
	if index < _timers.size():
		_timers[index].start(delay)

func _randomized_warning_time() -> float:
	var variation := base_warning_time * warning_variation_percent / 100.0
	return randf_range(base_warning_time - variation, base_warning_time + variation)

func _buyer_name(index: int) -> String:
	return "Buyer %02d" % (index + 1)
