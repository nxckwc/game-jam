extends CanvasLayer

@export_category("Endings")
@export var good_ending: PackedScene
@export var bad_ending: PackedScene
@export var mini_quota_ending: PackedScene
@export var bankrupt_ending: PackedScene
@onready var game_manager: GameManager = $"../GameManager"

var _ending_started := false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS

	game_manager.ending_triggered.connect(_on_ending_triggered)


func _on_ending_triggered(result: GameManager.EndingResult) -> void:
	if _ending_started:
		return

	var ending_scene: PackedScene

	match result:
		GameManager.EndingResult.WON:
			ending_scene = good_ending

		GameManager.EndingResult.FINAL_QUOTA_FAILED:
			ending_scene = bad_ending

		GameManager.EndingResult.MINI_QUOTA_FAILED:
			ending_scene = mini_quota_ending
		
		GameManager.EndingResult.BANKRUPT:
			ending_scene = bankrupt_ending

	if ending_scene == null:
		push_error("Ending scene not assigned.")
		return

	_ending_started = true

	if result == GameManager.EndingResult.WON:
		SFX.play(&"game_win")
	else:
		SFX.play(&"game_lose")

	get_tree().paused = true

	_show_ending.call_deferred(ending_scene)


func _show_ending(ending_scene: PackedScene) -> void:
	var ending := ending_scene.instantiate()
	ending.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ending)
