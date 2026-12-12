extends TabContainer

@export var blackout_scene: PackedScene

var _market_manager: MarketManagerService
var _blackout_pages: Dictionary[Store, Control] = {}


func _ready() -> void:
	_market_manager = GameManagerScene.get_market_manager()

	tab_changed.connect(_on_tab_changed)

	if _market_manager == null:
		return

	if blackout_scene == null:
		push_error("TabGroup: Blackout scene not assigned.")
		return

	_create_blackout_pages()

	_market_manager.modifier_started.connect(_on_modifier_changed)
	_market_manager.modifier_ended.connect(_on_modifier_changed)

	_refresh_blackouts()


func _create_blackout_pages() -> void:
	for index in range(get_tab_count()):
		var tab := get_tab_control(index)
		var store := _get_store(index)

		if store == null:
			continue

		var page := blackout_scene.instantiate() as Control

		if page == null:
			continue

		page.hide()
		tab.add_child(page)
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		_blackout_pages[store] = page


func _refresh_blackouts() -> void:
	for store: Store in _blackout_pages:
		var page := _blackout_pages[store]
		var blocked := _market_manager.is_site_blocked(store.site_id)

		store.visible = not blocked
		page.visible = blocked


func _on_modifier_changed(
	_id: StringName,
	_modifier: Modifier
) -> void:
	_refresh_blackouts()


func _on_tab_changed(_tab: int) -> void:
	if not can_process():
		return

	SFX.play(&"ui_panel_next_back")


func _get_store(index: int) -> Store:
	var tab := get_tab_control(index)

	for child in tab.get_children():
		if child is Store:
			return child as Store

	return null
