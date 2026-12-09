class_name GameManager
extends Node

signal game_over
signal quota_changed
signal mini_quota_changed

@export var game_duration: float = 60.0 * 12 # 12 minutes in seconds (length of the game)
@export var mini_quota_settings: MiniQuotaSettings = MiniQuotaSettings.new()
var timer: Timer
var quota_timer: Timer
var mini_quota_spawn_timer: Timer
var mini_quota_timer: Timer
@onready var market_manager: MarketManagerService = get_node_or_null("MarketManager") as MarketManagerService
var current_quota_target: float = 0.0
var completed_quota_count: int = 0
var current_mini_quota_amount: float = 0.0
var current_mini_quota_deadline_seconds: float = 0.0
var completed_mini_quota_count: int = 0
var has_active_mini_quota: bool = false
var is_game_over: bool = false

func get_market_manager() -> MarketManagerService:
	return market_manager

func _ready() -> void:
	var scene_root := get_parent()
	if scene_root != null:
		timer = scene_root.get_node_or_null("Timer") as Timer
	if timer == null:
		return

	timer.wait_time = game_duration
	timer.start()
	if mini_quota_settings == null or not mini_quota_settings.validate():
		return

	quota_timer = Timer.new()
	quota_timer.one_shot = true
	quota_timer.timeout.connect(_on_quota_period_timeout)
	add_child(quota_timer)
	_start_next_quota()

	mini_quota_spawn_timer = Timer.new()
	mini_quota_spawn_timer.one_shot = true
	mini_quota_spawn_timer.timeout.connect(_on_mini_quota_spawn_timeout)
	add_child(mini_quota_spawn_timer)

	mini_quota_timer = Timer.new()
	mini_quota_timer.one_shot = true
	mini_quota_timer.timeout.connect(_on_mini_quota_timeout)
	add_child(mini_quota_timer)
	_schedule_next_mini_quota()

func try_remove_money(amount: float) -> bool:
	if not is_finite(amount) or amount < 0.0:
		push_error("Money removal amount must be a finite, non-negative value.")
		return false
	if amount > PlayerStats.Money:
		return false
	PlayerStats.Money -= amount
	return true

func pay_current_mini_quota() -> bool:
	if is_game_over or not has_active_mini_quota:
		return false
	if not try_remove_money(current_mini_quota_amount):
		return false

	has_active_mini_quota = false
	current_mini_quota_amount = 0.0
	current_mini_quota_deadline_seconds = 0.0
	completed_mini_quota_count += 1
	mini_quota_timer.stop()
	_schedule_next_mini_quota()
	return true

func _on_quota_period_timeout() -> void:
	if is_game_over:
		return
	if PlayerStats.Money < current_quota_target:
		_end_game("Quota not met. Required $%.2f, had $%.2f." % [current_quota_target, PlayerStats.Money])
		return

	completed_quota_count += 1
	_start_next_quota()

func _start_next_quota() -> void:
	current_quota_target = mini_quota_settings.roll_balance_target()
	quota_timer.start(mini_quota_settings.roll_duration_seconds())
	quota_changed.emit()

func _schedule_next_mini_quota() -> void:
	if is_game_over:
		return
	mini_quota_spawn_timer.start(mini_quota_settings.roll_spawn_interval_seconds())
	mini_quota_changed.emit()

func _on_mini_quota_spawn_timeout() -> void:
	if is_game_over:
		return
	var elapsed_game_fraction := 0.0
	if timer != null and timer.wait_time > 0.0:
		elapsed_game_fraction = clampf(
			(timer.wait_time - timer.time_left) / timer.wait_time,
			0.0,
			1.0
		)
	current_mini_quota_amount = roundf(mini_quota_settings.roll_mini_quota_amount(elapsed_game_fraction))
	current_mini_quota_deadline_seconds = mini_quota_settings.roll_mini_quota_deadline_seconds()
	has_active_mini_quota = true
	mini_quota_timer.start(current_mini_quota_deadline_seconds)
	mini_quota_changed.emit()

func _on_mini_quota_timeout() -> void:
	if has_active_mini_quota:
		_end_game(
			"Mini quota not paid. Required $%.2f, had $%.2f."
			% [current_mini_quota_amount, PlayerStats.Money]
		)

func _on_timer_timeout() -> void:
	_end_game("Time's up.")

func _end_game(reason: String) -> void:
	if is_game_over:
		return
	is_game_over = true
	if timer != null:
		timer.stop()
	if quota_timer != null:
		quota_timer.stop()
	if mini_quota_spawn_timer != null:
		mini_quota_spawn_timer.stop()
	if mini_quota_timer != null:
		mini_quota_timer.stop()
	if self != GameManagerScene:
		GameManagerScene._end_game(reason)
		return
	emit_signal("game_over")
	print("Game Over! " + reason)
	
