class_name GameManager
extends Node

signal game_over

@export var game_duration: float = 60.0 * 12 # 12 minutes in seconds (length of the game)
@onready var timer: Timer = $"../Timer"

func _ready():
	timer.wait_time = game_duration
	timer.start()

func _on_timer_timeout() -> void:
	timer.stop()
	emit_signal("game_over")
	print("Game Over! Time's up.")
	
