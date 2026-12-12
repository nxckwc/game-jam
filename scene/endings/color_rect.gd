class_name ConfettiBurst
extends ColorRect

@export var lifetime: float = 2.5
## Where the confetti shoots from, in this rect's pixels (the box opening).
@export var origin: Vector2 = Vector2(640, 480)

var _playing := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func burst(at: Vector2 = origin) -> void:
	var mat := material as ShaderMaterial
	if mat == null:
		push_error("ConfettiBurst: assign a ShaderMaterial using confetti.gdshader.")
		return
	if _playing:
		return
	_playing = true

	mat.set_shader_parameter("rect_size", size)
	mat.set_shader_parameter("origin", at)
	mat.set_shader_parameter("lifetime", lifetime)
	mat.set_shader_parameter("seed", randf() * 100.0)
	mat.set_shader_parameter("progress", 0.0)
	visible = true

	var tween := create_tween()
	tween.tween_method(
		func(v: float): mat.set_shader_parameter("progress", v),
		0.0, 1.0, lifetime
	)
	await tween.finished

	visible = false
	_playing = false
