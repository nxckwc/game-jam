class_name WinBox
extends AnimatedSprite2D

signal lid_opened
signal opening_finished

@export_category("Animation")
@export var close_animation: StringName = &"close"
@export var open_animation: StringName = &"open"

@export_category("Pivot")
## Pixel in the texture where the box touches the ground (bottom-center of the box).
@export var pivot_pixel: Vector2 = Vector2(640, 705)

@export_category("Tension")
@export var shake_distance: float = 5.0
@export var shake_rotation: float = 12.0
@export_range(1, 12, 1) var shake_count: int = 7
@export var shake_duration: float = 0.15
@export var compression_hold: float = 0.25
@export var compression_squash: Vector2 = Vector2(1.25, 0.70)

@export_category("Reveal")
@export var jump_height: float = 25.0
@export var landing_squash: Vector2 = Vector2(1.25, 0.75)
@export var opening_stretch: Vector2 = Vector2(0.85, 1.35)

var _rest_position: Vector2
var _rest_rotation: float
var _rest_scale: Vector2

var _opening := false
var _tween: Tween


func _ready() -> void:
	_move_pivot_to_box_base()

	_rest_position = position
	_rest_rotation = rotation_degrees
	_rest_scale = scale

	play(close_animation)


## Moves the sprite's pivot to the base of the box without shifting the artwork,
## so scale and rotation happen around the floor contact point.
func _move_pivot_to_box_base() -> void:
	var tex := sprite_frames.get_frame_texture(close_animation, 0)
	if tex == null:
		return

	centered = true
	var new_offset := tex.get_size() * 0.5 - pivot_pixel
	position -= (new_offset - offset) * scale
	offset = new_offset


func open_box() -> void:
	if _opening:
		return
	_opening = true

	_tween = create_tween()

	# Anticipation.
	_add_pose(Vector2.ZERO, -4.0, Vector2(1.06, 0.94), 0.25)

	# Increasingly violent shaking.
	for i in shake_count:
		var intensity := float(i + 1) / float(shake_count)
		var direction := -1.0 if i % 2 == 0 else 1.0

		_add_pose(
			Vector2(shake_distance * direction * intensity, -2.0 * intensity),
			shake_rotation * direction * intensity,
			Vector2(1.0 + intensity * 0.12, 1.0 - intensity * 0.12),
			shake_duration * lerpf(1.0, 0.45, intensity),
			Tween.TRANS_SINE,
			Tween.EASE_OUT
		)

	# Compress before the burst.
	_add_pose(Vector2(0.0, 3.0), 0.0, compression_squash, 0.18,
			Tween.TRANS_QUAD, Tween.EASE_IN)

	# Hold.
	_tween.tween_interval(compression_hold)

	# Reveal.
	_tween.tween_callback(play.bind(open_animation))
	_tween.tween_callback(lid_opened.emit)

	_add_pose(Vector2(0.0, -jump_height), 5.0, opening_stretch, 0.16,
			Tween.TRANS_QUAD, Tween.EASE_OUT)

	# Fall.
	_add_pose(Vector2.ZERO, -3.0, Vector2(0.95, 1.08), 0.20,
			Tween.TRANS_QUAD, Tween.EASE_IN)

	# Impact squash.
	_add_pose(Vector2.ZERO, 0.0, landing_squash, 0.07,
			Tween.TRANS_QUAD, Tween.EASE_OUT)

	# Elastic recovery.
	_add_pose(Vector2.ZERO, 0.0, Vector2.ONE, 0.65,
			Tween.TRANS_ELASTIC, Tween.EASE_OUT)

	await _tween.finished
	opening_finished.emit()


## Appends one pose to the running tween (position, rotation and scale in parallel).
func _add_pose(
	move: Vector2,
	angle: float,
	stretch: Vector2,
	duration: float,
	transition: Tween.TransitionType = Tween.TRANS_SINE,
	easing: Tween.EaseType = Tween.EASE_IN_OUT
) -> void:
	_tween.tween_property(self, "position", _rest_position + move, duration) \
		.set_trans(transition).set_ease(easing)

	_tween.parallel().tween_property(self, "rotation_degrees", _rest_rotation + angle, duration) \
		.set_trans(transition).set_ease(easing)

	_tween.parallel().tween_property(self, "scale", _rest_scale * stretch, duration) \
		.set_trans(transition).set_ease(easing)
