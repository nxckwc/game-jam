extends Node

signal modifier_started(id: StringName, category: int, multiplier: float, duration: float)
signal modifier_ended(id: StringName, category: int)
signal prices_changed

const ALL_CATEGORIES := -1

const QUALITY_MULT := {
	Item.ItemQuality.MINT: 1.5,
	Item.ItemQuality.GOOD: 1.0,
	Item.ItemQuality.FAIR: 0.7,
	Item.ItemQuality.POOR: 0.4,
}

var _modifiers: Dictionary = {} # id -> { category, multiplier }

func get_price(item: Item) -> int:
	var price: float = item.item_base_value * QUALITY_MULT[item.item_quality]
	for mod in _modifiers.values():
		if mod.category == ALL_CATEGORIES or mod.category == item.item_category:
			price *= mod.multiplier
	return roundi(price)

func add_modifier(id: StringName, category: int, multiplier: float, duration: float) -> void:
	if _modifiers.has(id):
		return
	_modifiers[id] = { "category": category, "multiplier": multiplier }
	modifier_started.emit(id, category, multiplier, duration)
	prices_changed.emit()

	await get_tree().create_timer(duration).timeout

	_modifiers.erase(id)
	modifier_ended.emit(id, category)
	prices_changed.emit()
