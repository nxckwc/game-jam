class_name Restocker
extends Node

signal restock_requested

@export_range(0.1, 3600.0, 0.1) var base_restock_time: float = 30.0
@export_range(0.0, 50.0, 0.1) var restock_variation_percent: float = 5.0
@export_range(1, 999, 1) var minimum_items_per_restock: int = 2

var _timer: Timer
var _is_active: bool = true

func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)
	_schedule_next_restock()

func start_restocking() -> void:
	_is_active = true
	_schedule_next_restock()

func stop_restocking() -> void:
	_is_active = false
	if _timer != null:
		_timer.stop()

func get_restock_batch_size(available_item_count: int) -> int:
	if available_item_count <= 0:
		return 0
	return randi_range(mini(minimum_items_per_restock, available_item_count), available_item_count)

func _on_timer_timeout() -> void:
	if not _is_active:
		return

	restock_requested.emit()
	_schedule_next_restock()

func _schedule_next_restock() -> void:
	if not _is_active or _timer == null:
		return

	var variation := base_restock_time * restock_variation_percent / 100.0
	_timer.start(randf_range(base_restock_time - variation, base_restock_time + variation))
