class_name Buyer
extends Node

signal purchase_requested(item: Item)

@export_range(0.1, 60.0, 0.1) var purchase_interval: float = 5.0

var _purchase_timer: Timer
var _listed_items: Array[Item] = []

func _ready() -> void:
	_purchase_timer = Timer.new()
	_purchase_timer.wait_time = purchase_interval
	_purchase_timer.timeout.connect(_on_purchase_timer_timeout)
	add_child(_purchase_timer)
	_purchase_timer.start()

func request_purchase(item: Item) -> void:
	purchase_requested.emit(item)

func on_item_listed(item: Item) -> void:
	if not _listed_items.has(item):
		_listed_items.append(item)

func on_item_removed(item: Item) -> void:
	_listed_items.erase(item)

func _on_purchase_timer_timeout() -> void:
	if _listed_items.is_empty():
		return

	request_purchase(_listed_items.pick_random())
