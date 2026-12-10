extends TextureButton

## Pause after the CRT has finished turning on, before the anchor starts speaking.
@export_range(0.0, 3.0, 0.05, "suffix:s") var padding_before := 0.3
## Pause after the anchor finishes speaking, before the CRT starts turning off.
@export_range(0.0, 3.0, 0.05, "suffix:s") var padding_after := 0.5
## How long the anchor talks for modifiers that have no voiceline yet.
@export_range(0.5, 10.0, 0.5, "suffix:s") var fallback_talk_time := 3.0

@onready var anchor: AnimatedSprite2D = $anchor
@onready var overlay: CrtOverlay = $overlay
@onready var news_picture: TextureRect = $NewsItem
@onready var off_screen: ColorRect = $OffScreen

var _voice := AudioStreamPlayer.new()
var _queue: Array[Dictionary] = []
var _broadcasting := false
var _market_manager: MarketManagerService


func _ready() -> void:
	add_child(_voice)
	overlay.set_idle()
	_set_screen_on(false)
	_market_manager = GameManagerScene.get_market_manager()
	if _market_manager == null:
		push_error("News anchor requires the GameManagerScene MarketManager.")
		return
	_market_manager.modifier_started.connect(_on_modifier_started)
	_market_manager.modifier_ended.connect(_on_modifier_ended)


func _on_modifier_started(_id: StringName, modifier: Modifier) -> void:
	_enqueue(modifier, true)


func _on_modifier_ended(_id: StringName, modifier: Modifier) -> void:
	_enqueue(modifier, false)


func _set_screen_on(on: bool) -> void:
	off_screen.visible = not on
	anchor.visible = on
	news_picture.visible = on


func _enqueue(modifier: Modifier, started: bool) -> void:
	if modifier.get_news_texture() == null:
		push_warning("Modifier '%s' has no news_item, skipping broadcast." % modifier.modifier_name)
		return
	_queue.append({"modifier": modifier, "started": started})
	if not _broadcasting:
		_run_broadcast()


func _run_broadcast() -> void:
	_broadcasting = true
	news_picture.texture = null
	_set_screen_on(true)
	overlay.play_boot()
	await get_tree().create_timer(overlay.boot_duration).timeout

	while not _queue.is_empty():
		var entry: Dictionary = _queue.pop_front()
		var modifier: Modifier = entry["modifier"]
		var started: bool = entry["started"]
		news_picture.texture = modifier.get_news_texture()
		await get_tree().create_timer(padding_before).timeout

		var talk_time := modifier.get_voiceline_length(started)
		var line := modifier.get_voiceline(started)
		if line != null:
			_voice.stream = line
			_voice.play()
		if talk_time <= 0.0:
			talk_time = fallback_talk_time
		anchor.play(&"talk")
		await get_tree().create_timer(talk_time).timeout
		anchor.stop()
		anchor.frame = 0
		await get_tree().create_timer(padding_after).timeout

	overlay.play_boot_out()
	await overlay.boot_out_finished
	_set_screen_on(false)
	news_picture.texture = null
	_broadcasting = false
	if not _queue.is_empty():
		_run_broadcast()


# DEBUG: F1 forces a random modifier. Delete when no longer needed.
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		if _market_manager != null:
			_market_manager.add_random_modifier()
