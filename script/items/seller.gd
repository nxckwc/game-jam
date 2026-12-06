class_name Seller
extends Node

signal listing_requested(item: Item)

@export var item_pool: Array[Item] = []
@export_range(0.1, 60.0, 0.1) var listing_interval: float = 3.0

var _listing_timer: Timer
var _available_items: Array[Item] = []

func _ready() -> void:
	for item: Item in item_pool:
		if item != null and not _available_items.has(item):
			_available_items.append(item)

	_listing_timer = Timer.new()
	_listing_timer.wait_time = listing_interval
	_listing_timer.timeout.connect(_on_listing_timer_timeout)
	add_child(_listing_timer)

func start_selling() -> void:
	if _listing_timer == null:
		push_error("Seller timer has not been initialized.")
		return
	if not _listing_timer.is_stopped():
		return
	if _available_items.is_empty():
		return

	_request_next_listing()
	if _available_items.is_empty():
		return
	_listing_timer.start()

func stop_selling() -> void:
	if _listing_timer != null:
		_listing_timer.stop()

func on_listing_result(item: Item, _succeeded: bool) -> void:
	_available_items.erase(item)
	if _available_items.is_empty():
		stop_selling()

func _on_listing_timer_timeout() -> void:
	if _available_items.is_empty():
		stop_selling()
		return

	_request_next_listing()

func _request_next_listing() -> void:
	if _available_items.is_empty():
		return
	listing_requested.emit(_available_items.pick_random())