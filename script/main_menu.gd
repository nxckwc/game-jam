extends Control

@export var game_scene: PackedScene


func _ready() -> void:
	$Content/VBoxContainer/PlayButton.grab_focus()


func _on_play_pressed() -> void:
	if game_scene == null:
		push_error("MainMenu: Game scene is not assigned.")
		return
	var error := get_tree().change_scene_to_packed(game_scene)
	if error != OK:
		push_error("MainMenu: Could not open game scene: %s" % error_string(error))


func _on_quit_pressed() -> void:
	get_tree().quit()
