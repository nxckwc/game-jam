extends TabContainer


func _ready() -> void:
	tab_changed.connect(_on_tab_changed)


func _on_tab_changed(_tab: int) -> void:
	if not can_process():
		return

	SFX.play(&"ui_panel_next_back")
