extends Control

@export_file("*.tscn") var next_scene: String = "res://scene/MainMenu.tscn"

@onready var video: VideoStreamPlayer = $VideoStreamPlayer

var _loaded_scene: PackedScene
var _video_finished := false
var _transitioning := false
var _loading_label := Label.new()


func _ready() -> void:
	_setup_loading_label()

	video.loop = false
	video.finished.connect(_on_video_finished)

	var error := ResourceLoader.load_threaded_request(
		next_scene,
		"PackedScene",
		false
	)

	if error != OK:
		_loading_failed(error_string(error))
		return

	if video.stream != null:
		video.play()
	else:
		_on_video_finished()


func _process(_delta: float) -> void:
	var progress: Array = []

	match ResourceLoader.load_threaded_get_status(next_scene, progress):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if not progress.is_empty():
				_loading_label.text = "Loading... %d%%" % int(
					progress[0] * 100.0
				)

		ResourceLoader.THREAD_LOAD_LOADED:
			_loaded_scene = ResourceLoader.load_threaded_get(
				next_scene
			) as PackedScene

			set_process(false)

			if _loaded_scene == null:
				_loading_failed("Invalid scene.")
				return

			_try_continue()

		ResourceLoader.THREAD_LOAD_FAILED, \
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_loading_failed("Unable to load resources.")


func _on_video_finished() -> void:
	_video_finished = true

	video.stop()
	video.hide()
	video.stream = null

	_loading_label.show()
	_try_continue()


func _try_continue() -> void:
	if _transitioning:
		return

	if not _video_finished or _loaded_scene == null:
		return

	_transitioning = true
	set_process(false)
	_change_scene.call_deferred()


func _change_scene() -> void:
	var error := get_tree().change_scene_to_packed(_loaded_scene)

	if error != OK:
		_loading_failed(error_string(error))


func _setup_loading_label() -> void:
	add_child(_loading_label)

	_loading_label.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_label.text = "Loading..."
	_loading_label.hide()


func _loading_failed(reason: String) -> void:
	set_process(false)

	video.stop()
	video.hide()

	_loading_label.text = "Failed to load game."
	_loading_label.show()

	push_error("SplashScreen: " + reason)
