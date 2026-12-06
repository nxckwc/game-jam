class_name Buyer
extends Node

signal purchase_requested(item: Item, buyer_name: String)

@export_range(1, 15, 1) var bot_count: int = 1
@export_range(0.1, 60.0, 0.1) var purchase_interval: float = 5.0

var _listed_items: Array[Item] = []

func _ready() -> void:
	for index in range(bot_count):
		var timer := Timer.new()
		timer.wait_time = purchase_interval
		timer.timeout.connect(_on_purchase_timer_timeout.bind(_buyer_name(index)))
		add_child(timer)
		var initial_delay := purchase_interval
		if index > 0:
			initial_delay = randf_range(0.1, purchase_interval)
		timer.start(initial_delay)

func request_purchase(item: Item, buyer_name: String = "Player") -> void:
	purchase_requested.emit(item, buyer_name)

func on_item_listed(item: Item, _seller_name: String) -> void:
	if not _listed_items.has(item):
		_listed_items.append(item)

func on_item_removed(item: Item, _buyer_name: String) -> void:
	_listed_items.erase(item)

func _on_purchase_timer_timeout(buyer_name: String) -> void:
	if _listed_items.is_empty():
		return

	request_purchase(_listed_items.pick_random(), buyer_name)

func _buyer_name(index: int) -> String:
	return "Buyer %02d" % (index + 1)
