extends RefCounted

static func zoom_towards(
	target: Control,
	focus_origin: Vector2,
	focus_size: Vector2,
	viewport_size: Vector2,
	zoom_in: bool,
	duration_seconds: float = 0.32
) -> Tween:
	var end_scale := viewport_size / focus_size.max(Vector2.ONE)
	var target_scale := end_scale if zoom_in else Vector2.ONE
	var target_position := -focus_origin * end_scale if zoom_in else Vector2.ZERO
	return animate_transform(target, target_position, target_scale, duration_seconds)

static func animate_transform(
	target: Control,
	position: Vector2,
	scale: Vector2,
	duration_seconds: float = 0.32
) -> Tween:
	var tween := target.create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(target, "position", position, duration_seconds)
	tween.tween_property(target, "scale", scale, duration_seconds)
	return tween

static func animate_layout(
	target: Control,
	anchors: Vector4,
	offsets: Vector4,
	duration_seconds: float = 0.32
) -> Tween:
	var tween := target.create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(target, "anchor_left", anchors.x, duration_seconds)
	tween.tween_property(target, "anchor_top", anchors.y, duration_seconds)
	tween.tween_property(target, "anchor_right", anchors.z, duration_seconds)
	tween.tween_property(target, "anchor_bottom", anchors.w, duration_seconds)
	tween.tween_property(target, "offset_left", offsets.x, duration_seconds)
	tween.tween_property(target, "offset_top", offsets.y, duration_seconds)
	tween.tween_property(target, "offset_right", offsets.z, duration_seconds)
	tween.tween_property(target, "offset_bottom", offsets.w, duration_seconds)
	return tween
