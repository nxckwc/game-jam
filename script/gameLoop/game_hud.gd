extends PanelContainer

@onready var responsive_area: Control = $ResponsiveArea
@onready var page: VBoxContainer = $ResponsiveArea/Page
@onready var header: HBoxContainer = $ResponsiveArea/Page/Header
@onready var game_time_label: Label = $ResponsiveArea/Page/Header/ClockLabel
@onready var main_quota_label: Label = $ResponsiveArea/Page/Header/MainQuotaLabel
@onready var mini_quota_row: HBoxContainer = $ResponsiveArea/Page/MiniQuotaRow
@onready var mini_quota_amount_label: Label = $ResponsiveArea/Page/MiniQuotaRow/MiniQuotaAmountLabel
@onready var pay_button: Button = $ResponsiveArea/Page/MiniQuotaRow/PayButton
@onready var deadline_progress: ProgressBar = $ResponsiveArea/Page/DeadlineProgress
@export_category("Audio")
@export var time_warning_seconds: int = 60
@export var countdown_seconds: int = 10
@export var mini_quota_countdown_seconds: int = 5

var _last_mini_quota_seconds: int = -1
var _game_manager: GameManager
var _last_game_seconds: int = -1
var _focused: bool = false

func set_focused(focused: bool) -> void:
	if _focused == focused:
		return
	_focused = focused
	call_deferred("_fit_content")

func _ready() -> void:
	responsive_area.resized.connect(_fit_content)
	pay_button.pressed.connect(_on_pay_button_pressed)
	call_deferred("_fit_content")

	var current_scene := get_tree().current_scene
	if current_scene == null:
		push_error("Game HUD requires an active game scene.")
		return
	_game_manager = current_scene.get_node_or_null("GameManager") as GameManager
	if _game_manager == null:
		push_error("Game HUD requires a GameManager node in the active scene.")
		return

	PlayerStats.money_changed.connect(_refresh_ui)
	_game_manager.quota_changed.connect(_refresh_ui)
	_game_manager.mini_quota_changed.connect(_refresh_ui)
	_refresh_ui()
	_update_clock()

func _process(_delta: float) -> void:
	if _game_manager != null:
		_update_clock()
		_update_mini_quota_deadline()

func _refresh_ui() -> void:
	if _game_manager == null:
		return

	main_quota_label.text = "$%.0f/$%.0f" % [
		PlayerStats.Money,
		_game_manager.current_quota_target
	]
	var has_active_task := _game_manager.has_active_mini_quota
	mini_quota_row.visible = has_active_task
	deadline_progress.visible = has_active_task

	if has_active_task:
		mini_quota_amount_label.text = "$%.0f" % _game_manager.current_mini_quota_amount
		var can_pay := PlayerStats.Money >= _game_manager.current_mini_quota_amount
		pay_button.disabled = not can_pay
	else:
		pay_button.disabled = true
	call_deferred("_fit_content")

func _on_pay_button_pressed() -> void:
	if _game_manager == null:
		return
	_game_manager.pay_current_mini_quota()

func _update_clock() -> void:
	if _game_manager.timer == null:
		return

	var game_seconds := int(ceil(maxf(
		_game_manager.timer.time_left, 0.0
	)))

	if game_seconds == _last_game_seconds:
		return

	_last_game_seconds = game_seconds
	game_time_label.text = _format_time(game_seconds)

	if _game_manager.is_game_over:
		return

	if game_seconds == time_warning_seconds:
		SFX.play(&"time_warning")


func _update_mini_quota_deadline() -> void:
	if _game_manager.is_game_over:
		return

	if not _game_manager.has_active_mini_quota:
		_last_mini_quota_seconds = -1
		return

	if _game_manager.mini_quota_timer == null:
		return

	var remaining := maxf(
		_game_manager.mini_quota_timer.time_left, 0.0
	)

	deadline_progress.max_value = maxf(
		_game_manager.current_mini_quota_deadline_seconds, 1.0
	)

	deadline_progress.value = clampf(
		remaining, 0.0, deadline_progress.max_value
	)

	var seconds := ceili(remaining)

	if seconds == _last_mini_quota_seconds:
		return

	_last_mini_quota_seconds = seconds

	if seconds > 0 and seconds <= mini_quota_countdown_seconds:
		SFX.play(&"timer_countdown_auctions")
func _fit_content() -> void:
	var available_size := responsive_area.size
	if available_size.x <= 0.0 or available_size.y <= 0.0:
		return

	var font_scale := 1.5 if _focused else 1.0
	game_time_label.add_theme_font_size_override("font_size", roundi(20.0 * font_scale))
	main_quota_label.add_theme_font_size_override("font_size", roundi(17.0 * font_scale))
	mini_quota_amount_label.add_theme_font_size_override("font_size", roundi(18.0 * font_scale))
	pay_button.add_theme_font_size_override("font_size", roundi(13.0 * font_scale))

	header.add_theme_constant_override("separation", 8 if _focused else 4)
	page.add_theme_constant_override("separation", 10 if _focused else 4)
	mini_quota_row.add_theme_constant_override("separation", 10 if _focused else 6)
	deadline_progress.custom_minimum_size.y = 12 if _focused else 8
	pay_button.custom_minimum_size = Vector2(78, 40) if _focused else Vector2(52, 28)

	page.position = Vector2.ZERO
	page.size = available_size
	page.scale = Vector2.ONE

func _format_time(total_seconds: int) -> String:
	var minutes := floori(float(total_seconds) / 60.0)
	var seconds := total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]
