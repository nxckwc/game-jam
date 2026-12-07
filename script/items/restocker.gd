class_name Restocker
extends Node

signal restock_requested

@export_range(0.1, 3600.0, 0.1) var base_restock_time: float = 30.0
@export_range(0.0, 50.0, 0.1) var restock_variation_percent: float = 5.0
@export_range(1, 20, 1) var minimum_items_per_restock: int = 2
@export_range(1, 20, 1) var maximum_items_per_restock: int = 5
@export_range(1, 20, 1) var minimum_quantity_per_product: int = 1
@export_range(1, 20, 1) var maximum_quantity_per_product: int = 20

var _restock_timer: Timer
var _is_restocking: bool = true

func _ready() -> void:
	_restock_timer = Timer.new()
	_restock_timer.one_shot = true
	_restock_timer.timeout.connect(_on_restock_timer_timeout)
	add_child(_restock_timer)
	_schedule_next_restock()

func start_restocking() -> void:
	_is_restocking = true
	_schedule_next_restock()

func stop_restocking() -> void:
	_is_restocking = false
	if _restock_timer != null:
		_restock_timer.stop()

func get_restock_batch_size(available_item_count: int) -> int:
	if available_item_count <= 0:
		return 0
	var maximum_batch_size := mini(maximum_items_per_restock, available_item_count)
	var minimum_batch_size := mini(minimum_items_per_restock, maximum_batch_size)
	return randi_range(minimum_batch_size, maximum_batch_size)

func get_random_restock_quantity() -> int:
	var minimum_quantity := mini(minimum_quantity_per_product, maximum_quantity_per_product)
	var maximum_quantity := maxi(minimum_quantity_per_product, maximum_quantity_per_product)
	return randi_range(minimum_quantity, maximum_quantity)

func _on_restock_timer_timeout() -> void:
	if not _is_restocking:
		return

	restock_requested.emit()
	_schedule_next_restock()

func _schedule_next_restock() -> void:
	if not _is_restocking or _restock_timer == null:
		return

	var variation_seconds := base_restock_time * restock_variation_percent / 100.0
	var minimum_delay := base_restock_time - variation_seconds
	var maximum_delay := base_restock_time + variation_seconds
	_restock_timer.start(randf_range(minimum_delay, maximum_delay))
