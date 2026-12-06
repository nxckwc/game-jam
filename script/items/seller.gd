class_name Seller
extends Node

@export var site_inventory: SiteInventory
@export_range(0.1, 60.0, 0.1) var listing_interval: float = 3.0

var _listing_timer: Timer

func _ready() -> void:
	if site_inventory == null:
		push_error("Seller requires a SiteInventory reference.")
		return

	_listing_timer = Timer.new()
	_listing_timer.wait_time = listing_interval
	_listing_timer.timeout.connect(_on_listing_timer_timeout)
	add_child(_listing_timer)
	start_selling()

func start_selling() -> void:
	if site_inventory == null or _listing_timer == null:
		push_error("Seller cannot start without a SiteInventory and initialized timer.")
		return
	if not _listing_timer.is_stopped():
		return
	if not _list_next_item():
		return

	_listing_timer.start()

func stop_selling() -> void:
	if _listing_timer != null:
		_listing_timer.stop()

func _on_listing_timer_timeout() -> void:
	if not _list_next_item():
		stop_selling()

func _list_next_item() -> bool:
	var available_items := site_inventory.get_available_items()
	if available_items.is_empty():
		return false

	return site_inventory.list_item(available_items.pick_random())