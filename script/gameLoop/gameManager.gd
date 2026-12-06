extends Node

signal game_over

@export var game_duration: float = 60.0 * 12 # 12 minutes in seconds (length of the game)
var timer: Timer

func _ready() -> void:
	var scene_root := get_parent()
	if scene_root != null:
		timer = scene_root.get_node_or_null("Timer") as Timer
	if timer == null:
		return
	timer.wait_time = game_duration
	timer.start()

func try_remove_money(amount: float) -> bool:
	if not is_finite(amount) or amount < 0.0:
		push_error("Money removal amount must be a finite, non-negative value.")
		return false
	if amount > PlayerStats.Money:
		return false
	PlayerStats.Money -= amount
	return true

func _on_timer_timeout() -> void:
	timer.stop()
	emit_signal("game_over")
	print("Game Over! Time's up.")
	
