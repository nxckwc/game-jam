class_name MarketManagerService
extends Node

signal modifier_started(id: StringName, modifier: Modifier)
signal modifier_ended(id: StringName, modifier: Modifier)

@export var modifier_list: Array[Modifier] = []

@export_category("Modifier Settings")
@export var mdofier_reroll_interval: float = 30.0
@export_range(0.01, 0.5) var modifer_reroll_variation: float = 0.1

@onready var _reroll_timer: Timer = $'RerollTimer'

var _active_modifiers: Dictionary = {} # id -> Modifier
var _modifier_timers: Dictionary = {} # id -> SceneTreeTimer
var _next_random_modifier_id := 0

# Reroll timer management functions ---------------------------------------------------------------

func _ready() -> void:
	_reroll_timer.wait_time = mdofier_reroll_interval * randf_range(1 - modifer_reroll_variation, 1 + modifer_reroll_variation)
	_reroll_timer.start()

func _on_reroll_timer_timeout() -> void:
	_reroll_timer.wait_time = mdofier_reroll_interval * randf_range(1 - modifer_reroll_variation, 1 + modifer_reroll_variation)
	_reroll_timer.start()
	add_random_modifier()


# Price calculation functions ---------------------------------------------------------------

func get_price(item: Item) -> int:
	if item == null:
		push_error("Cannot calculate a price for a null item.")
		return -1

	var price: float = item.item_base_value * Item.QUALITY_MULT[item.item_quality]
	for modifier: Modifier in _active_modifiers.values():
		if modifier.modifier_category == Item.ItemCategory.ALL \
		or modifier.modifier_category == item.item_category:
			price = modifier.apply(item, price)
			if not is_finite(price) or price < 0.0:
				push_error("Modifier '%s' returned an invalid item price." % modifier.modifier_name)
				return -1
	return roundi(price)

# Modifer management functions ---------------------------------------------------------------

func add_random_modifier() -> void:
	var available_modifiers: Array[Modifier] = []
	for modifier: Modifier in modifier_list:
		if not _active_modifiers.values().has(modifier):
			available_modifiers.append(modifier)

	if available_modifiers.is_empty():
		push_warning("Cannot add a random modifier: no inactive modifiers are available.")
		return

	var modifier: Modifier = available_modifiers.pick_random()
	var id := StringName("random_modifier_%d" % _next_random_modifier_id)
	_next_random_modifier_id += 1
	while _active_modifiers.has(id):
		id = StringName("random_modifier_%d" % _next_random_modifier_id)
		_next_random_modifier_id += 1
	add_modifier(id, modifier)

func add_modifier(id: StringName, modifier: Modifier) -> void:
	if _active_modifiers.has(id) or _active_modifiers.values().has(modifier):
		return
	modifier.begin_effect()
	_active_modifiers[id] = modifier

	# Create a timer for the modifier duration with a slight random variation to avoid all modifiers expiring always at the same time
	var timer := get_tree().create_timer(
		modifier.duaration * randf_range(0.95, 1.05),
		false
	)
	_modifier_timers[id] = timer
	# Dynamically bind the modifier and timer to the timeout signal to ensure the correct modifier is removed when the timer ends
	timer.timeout.connect(_on_modifier_timer_timeout.bind(id, modifier, timer))
	modifier_started.emit(id, modifier)

func remove_modifier(id: StringName) -> void:
	if not _active_modifiers.has(id):
		return
	var modifier: Modifier = _active_modifiers[id]
	_active_modifiers.erase(id)
	_modifier_timers.erase(id)
	modifier_ended.emit(id, modifier)

func _on_modifier_timer_timeout(id: StringName, modifier: Modifier, timer: SceneTreeTimer) -> void:
	if _modifier_timers.get(id) != timer:
		return
	_modifier_timers.erase(id)
	if _active_modifiers.get(id) == modifier:
		remove_modifier(id)
		
func is_site_blocked(site_id: StringName) -> bool:
	if site_id == &"":
		return false

	for modifier: Modifier in _active_modifiers.values():
		if modifier.blocks_site(site_id):
			return true

	return false
