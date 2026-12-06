class_name Seller
extends Node

signal listing_requested(seller_name: String)

@export_range(1, 15, 1) var bot_count: int = 1
@export_range(0.1, 60.0, 0.1) var listing_interval: float = 3.0

var _listing_timers: Array[Timer] = []
var _is_selling: bool = false

func _ready() -> void:
	for index in range(bot_count):
		var seller_name := _seller_name(index)
		var timer := Timer.new()
		timer.wait_time = listing_interval
		timer.timeout.connect(_on_listing_timer_timeout.bind(seller_name))
		add_child(timer)
		_listing_timers.append(timer)

func start_selling() -> void:
	if _is_selling:
		return

	_is_selling = true
	_request_next_listing(_seller_name(0))
	for index in range(_listing_timers.size()):
		var initial_delay := listing_interval
		if index > 0:
			initial_delay = randf_range(0.1, listing_interval)
		_listing_timers[index].start(initial_delay)

func stop_selling() -> void:
	_is_selling = false
	for timer: Timer in _listing_timers:
		timer.stop()

func _on_listing_timer_timeout(seller_name: String) -> void:
	if not _is_selling:
		return

	_request_next_listing(seller_name)

func _request_next_listing(seller_name: String) -> void:
	if not _is_selling:
		return
	listing_requested.emit(seller_name)

func _seller_name(index: int) -> String:
	return "Seller %02d" % (index + 1)