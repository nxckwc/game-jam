class_name WinPrize
extends TextureRect

signal reveal_finished

@export_category("Reveal")
## How far below its final spot the prize starts (hidden inside the box).
@export var start_depth: float = 90.0
## How far past its final spot it flies before settling.
@export var overshoot_height: float = 45.0
@export var rise_duration: float = 0.4
@export var settle_duration: float = 0.7
@export var start_scale: float = 0.3
@export var peak_scale: float = 1.2

@export_category("Idle")
@export var bob_height: float = 6.0
@export var bob_tilt: float = 2.5
@export var bob_duration: float = 1.1

var _rest_position: Vector2
var _tween: Tween
var _idle_tween: Tween


func _ready() -> void:
	_rest_position = position
	pivot_offset = size * 0.5
	_hide_inside_box()


func _hide_inside_box() -> void:
	modulate.a = 0.0
	scale = Vector2.ONE * start_scale
	rotation_degrees = 0.0
	position = _rest_position + Vector2(0.0, start_depth)


func reveal() -> void:
	if _tween and _tween.is_running():
		return
	if _idle_tween:
		_idle_tween.kill()

	_hide_inside_box()
	_tween = create_tween()

	# Burst out of the box: rise past the target, grow, and tilt.
	_tween.set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, rise_duration * 0.35)
	_tween.tween_property(self, "position:y", _rest_position.y - overshoot_height, rise_duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE * peak_scale, rise_duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation_degrees", -14.0, rise_duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Settle into place with an elastic bounce.
	_tween.chain().set_parallel(true)
	_tween.tween_property(self, "position", _rest_position, settle_duration) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, settle_duration) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation_degrees", 0.0, settle_duration) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	await _tween.finished
	reveal_finished.emit()
	_start_idle()


func _start_idle() -> void:
	_idle_tween = create_tween().set_loops()
	_idle_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_idle_tween.set_parallel(true)
	_idle_tween.tween_property(self, "position:y", _rest_position.y - bob_height, bob_duration)
	_idle_tween.tween_property(self, "rotation_degrees", bob_tilt, bob_duration)

	_idle_tween.chain().set_parallel(true)
	_idle_tween.tween_property(self, "position:y", _rest_position.y, bob_duration)
	_idle_tween.tween_property(self, "rotation_degrees", -bob_tilt, bob_duration)
