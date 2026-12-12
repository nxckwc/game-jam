class_name GameManager
extends Node

signal game_over
signal game_won
signal quota_changed
signal mini_quota_changed
signal ending_triggered(result: EndingResult)

enum EndingResult {
	WON,
	FINAL_QUOTA_FAILED,
	MINI_QUOTA_FAILED,
	BANKRUPT
}


@export var game_duration: float = 60.0 * 12 # 12 minutes in seconds (length of the game)
@export var mini_quota_settings: MiniQuotaSettings = MiniQuotaSettings.new()
var timer: Timer
var mini_quota_spawn_timer: Timer
var mini_quota_timer: Timer
@onready var market_manager: MarketManagerService = get_node_or_null("MarketManager") as MarketManagerService
var current_quota_target: float = 0.0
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

	if not is_finite(game_duration) or game_duration <= 0.0:
		push_error("Game duration must be finite and positive.")
		return
	if mini_quota_settings == null or not mini_quota_settings.validate():
		return

	current_quota_target = mini_quota_settings.roll_balance_target()
	quota_changed.emit()
	timer.wait_time = game_duration
	timer.start()

	mini_quota_spawn_timer = Timer.new()
	mini_quota_spawn_timer.one_shot = true
	mini_quota_spawn_timer.timeout.connect(_on_mini_quota_spawn_timeout)
	add_child(mini_quota_spawn_timer)

	mini_quota_timer = Timer.new()
	mini_quota_timer.one_shot = true
	mini_quota_timer.timeout.connect(_on_mini_quota_timeout)
	add_child(mini_quota_timer)
	_schedule_next_mini_quota()
	PlayerStats.money_changed.connect(_on_money_changed)
	_check_bankruptcy.call_deferred()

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
	SFX.play(&"money_lose")
	return true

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
	SFX.play(&"ui_notif")

func _on_mini_quota_timeout() -> void:
	if has_active_mini_quota:
		_end_game(
			"Mini quota not paid. Required $%.2f, had $%.2f."
			% [current_mini_quota_amount, PlayerStats.Money],
			false,
			true
		)

func _on_timer_timeout() -> void:
	if PlayerStats.Money >= current_quota_target:
		_end_game("Final quota met.", true)
	else:
		_end_game(
			"Final quota not met. Required $%.2f, had $%.2f."
			% [current_quota_target, PlayerStats.Money]
		)

func _end_game(
	reason: String,
	successful: bool = false,
	mini_quota_failed: bool = false,
	bankrupt: bool = false
) -> void:
	if is_game_over:
		return

	is_game_over = true

	if timer != null:
		timer.stop()

	if mini_quota_spawn_timer != null:
		mini_quota_spawn_timer.stop()

	if mini_quota_timer != null:
		mini_quota_timer.stop()

	if self != GameManagerScene:
		GameManagerScene._end_game(
			reason,
			successful,
			mini_quota_failed,
			bankrupt
		)

		var result := EndingResult.FINAL_QUOTA_FAILED

		if successful:
			result = EndingResult.WON
		elif bankrupt:
			result = EndingResult.BANKRUPT
		elif mini_quota_failed:
			result = EndingResult.MINI_QUOTA_FAILED

		print("DEBUG: Ending triggered: ", EndingResult.keys()[result])
		ending_triggered.emit(result)
		return

	game_over.emit()

	if successful:
		game_won.emit()
		print("Game Won! " + reason)
	else:
		print("Game Over! " + reason)

func _on_money_changed() -> void:
	if not is_game_over and PlayerStats.Money <= 0.0:
		_check_bankruptcy.call_deferred()


func _check_bankruptcy() -> void:
	if is_game_over:
		return

	if PlayerStats.Money <= 0.0:
		_end_game("Player ran out of money.", false, false, true)
