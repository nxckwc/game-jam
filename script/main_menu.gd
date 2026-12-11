extends Control

@export var game_scene: PackedScene


func _ready() -> void:
	$Content/VBoxContainer/PlayButton.grab_focus()


func _on_play_pressed() -> void:
	print("DEBUG: Play pressed")

	if game_scene == null:
		push_error("MainMenu: Game scene is not assigned.")
		return

	print("DEBUG: Opening ", game_scene.resource_path)

	var error := get_tree().change_scene_to_packed(game_scene)

	print("DEBUG: Transition result: ", error_string(error))

func _on_quit_pressed() -> void:
	get_tree().quit()
