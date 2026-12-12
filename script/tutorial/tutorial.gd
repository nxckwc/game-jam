extends Control

@export_category("Dialogue")
@export var pages: Array[TutorialPage] = []
@export_range(1.0, 200.0, 1.0) var text_speed: float = 40.0

@export_category("Character")
@export var talk_animation: StringName = &"talk"

@onready var dialogue: RichTextLabel = $DialogueBox/Dialogue
@onready var character: AnimatedSprite2D = $AnimatedSprite2D

var _current_page: int = 0
var _transitioning := false
var _typing := false
var _initialized := false

var _text_tween: Tween
var _voice_player := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true

	add_child(_voice_player)
	_voice_player.finished.connect(_stop_speaking)

	_stop_speaking()
	_show_page.call_deferred()


func _input(event: InputEvent) -> void:
	if _transitioning or not _initialized:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			get_viewport().set_input_as_handled()

			if _typing:
				_complete_text()
			else:
				_next_page()


func _show_page() -> void:
	while _current_page < pages.size():
		if pages[_current_page] != null:
			break

		_current_page += 1

	if _current_page >= pages.size():
		_finish()
		return

	var page := pages[_current_page]

	_play_voice(page.voice_line)
	_animate_text(page.dialogue)

	_initialized = true


# Dialogue ------------------------------------------------

func _animate_text(text: String) -> void:
	if _text_tween:
		_text_tween.kill()

	dialogue.text = text
	dialogue.visible_characters = 0

	var character_count := dialogue.get_total_character_count()

	if character_count == 0:
		_complete_text()
		return

	_typing = true

	var duration := float(character_count) / text_speed

	_text_tween = create_tween()
	_text_tween.tween_property(
		dialogue,
		"visible_characters",
		character_count,
		duration
	)

	_text_tween.finished.connect(_complete_text)


func _complete_text() -> void:
	if _text_tween and _text_tween.is_running():
		_text_tween.kill()

	dialogue.visible_characters = -1
	_typing = false


func _next_page() -> void:
	SFX.play(&"ui_panel_next_back")

	_current_page += 1
	_show_page()


# Speaking ------------------------------------------------

func _play_voice(voice_line: AudioStream) -> void:
	_voice_player.stop()
	_stop_speaking()

	_voice_player.stream = voice_line

	if voice_line == null:
		return

	_voice_player.play()

	if character.sprite_frames != null:
		if character.sprite_frames.has_animation(talk_animation):
			character.play(talk_animation)


func _stop_speaking() -> void:
	character.stop()

	if character.sprite_frames == null:
		return

	if not character.sprite_frames.has_animation(character.animation):
		return

	if character.sprite_frames.get_frame_count(character.animation) > 0:
		character.frame = 0


# Finish tutorial -----------------------------------------

func _finish() -> void:
	if _transitioning:
		return

	_transitioning = true

	_voice_player.stop()
	_stop_speaking()
	_complete_text()

	hide()
	set_process_input(false)

	get_tree().paused = false
	queue_free()
