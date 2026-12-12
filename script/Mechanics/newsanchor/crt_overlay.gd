class_name CrtOverlay
extends Control

signal boot_out_finished

@export var boot_shader: Shader
@export_range(0.1, 3.0, 0.05, "suffix:s") var boot_duration := 0.75
@export_range(0.1, 3.0, 0.05, "suffix:s") var boot_out_duration := 0.4
@export_range(0.0, 1.0, 0.01) var min_opacity := 0.16
@export_range(0.0, 1.0, 0.01) var max_opacity := 0.30
@export_range(0.0, 1.0, 0.01) var off_opacity := 0.05
@export var static_texture: Texture2D

var progress := 0.0
var powering_off := false
var elapsed := 0.0
var boot_mask := ColorRect.new()
var boot_material := ShaderMaterial.new()


func _ready() -> void:
	boot_material.shader = boot_shader
	boot_material.set_shader_parameter(
		"static_texture", static_texture
	)

	boot_mask.material = boot_material
	boot_mask.color = Color.WHITE
	boot_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boot_mask)
	boot_mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func play_boot() -> void:
	powering_off = false
	progress = 0.0
	elapsed = 0.0
	set_process(true)
	self_modulate.a = min_opacity
	boot_mask.material = boot_material
	boot_mask.color = Color.WHITE
	boot_material.set_shader_parameter("progress", progress)
	boot_mask.visible = boot_shader != null
	


func set_idle() -> void:
	set_process(false)

	progress = 0.0
	powering_off = false

	boot_material.set_shader_parameter("progress", 0.0)
	boot_mask.visible = boot_shader != null

	self_modulate.a = off_opacity


func play_boot_out() -> void:
	powering_off = true
	boot_mask.show()
	set_process(true)


func _process(delta: float) -> void:
	elapsed += delta
	if powering_off:
		progress = move_toward(progress, 0.0, delta / boot_out_duration)
		if progress == 0.0 or boot_shader == null:
			set_idle()
			boot_out_finished.emit()
			return
	else:
		progress = move_toward(progress, 1.0, delta / boot_duration)
		if progress == 1.0:
			boot_mask.hide()

	if boot_mask.visible:
		boot_material.set_shader_parameter("progress", progress)

	var flicker := 0.5 + 0.32 * sin(elapsed * 13.0) + 0.18 * sin(elapsed * 31.0)
	self_modulate.a = lerpf(min_opacity, max_opacity, flicker)
