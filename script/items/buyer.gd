class_name Buyer
extends Node

signal item_purchased(item: Item)

@export var site_inventory: SiteInventory
@export_range(0.1, 60.0, 0.1) var purchase_interval: float = 5.0

var _purchase_timer: Timer

func _ready() -> void:
	if site_inventory == null:
		push_error("Buyer requires a SiteInventory reference.")
		return

	_purchase_timer = Timer.new()
	_purchase_timer.wait_time = purchase_interval
	_purchase_timer.timeout.connect(_on_purchase_timer_timeout)
	add_child(_purchase_timer)
	_purchase_timer.start()

func purchase_item(item: Item) -> bool:
	if site_inventory == null:
		push_error("Buyer requires a SiteInventory reference.")
		return false
	if not site_inventory.remove_item(item):
		return false

	item_purchased.emit(item)
	return true

func _on_purchase_timer_timeout() -> void:
	var listed_items := site_inventory.get_listed_items()
	if listed_items.is_empty():
		return

	purchase_item(listed_items.pick_random())
