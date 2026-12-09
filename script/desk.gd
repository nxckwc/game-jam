extends Control

const UIZoom = preload("res://script/UI/ui_zoom.gd")

@onready var room: AspectRatioContainer = $Room
@onready var monitor: TextureButton = $Room/Artwork/Monitor
@onready var browser: Control = $PageViewport/Browser  # tabs + ad layer, moved together
@onready var open_site: Control = $OpenSite
@onready var page_view: SubViewport = $PageViewport
@onready var tablet_container: SubViewportContainer = $TabletViewportContainer
@onready var tablet_viewport: SubViewport = $TabletViewportContainer/TabletViewport
@onready var tablet_screen: Control = $TabletViewportContainer/TabletViewport/QuotaTabletScreen
@onready var tablet_focus_button: Button = $TabletFocusButton
@onready var tablet_hud: Control = $TabletViewportContainer/TabletViewport/QuotaTabletScreen/GameHUD

var site_open := false
var tablet_open := false
var zoom_tween: Tween
var tablet_zoom_tween: Tween
var tablet_room_zoom_tween: Tween
var _tablet_anchors: Vector4
var _tablet_offsets: Vector4


func _ready() -> void:
	monitor.pressed.connect(_set_site_open.bind(true))
	tablet_focus_button.pressed.connect(_set_tablet_open.bind(true))
	resized.connect(_size_preview)
	monitor.texture_normal = page_view.get_texture()
	_tablet_anchors = Vector4(
		tablet_screen.anchor_left,
		tablet_screen.anchor_top,
		tablet_screen.anchor_right,
		tablet_screen.anchor_bottom
	)
	_tablet_offsets = Vector4(
		tablet_screen.offset_left,
		tablet_screen.offset_top,
		tablet_screen.offset_right,
		tablet_screen.offset_bottom
	)
	_size_preview()
	monitor.grab_focus()


func _size_preview() -> void:
	var viewport_size := Vector2i(size.round()).max(Vector2i(2, 2))
	page_view.size = viewport_size
	tablet_viewport.size = viewport_size


func _set_site_open(opened: bool) -> void:
	if site_open == opened:
		return
	site_open = opened
	if opened:
		tablet_screen.hide()
		tablet_focus_button.hide()
	if zoom_tween:
		zoom_tween.kill()
	monitor.release_focus()
	monitor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not opened and browser.get_parent() == open_site:
		browser.reparent(page_view, false)
	open_site.hide()
	room.show()
	var monitor_origin: Vector2 = monitor.get_parent().position + monitor.position
	zoom_tween = UIZoom.zoom_towards(room, monitor_origin, monitor.size, size, opened)
	zoom_tween.chain().tween_callback(_finish_zoom)


func _set_tablet_open(opened: bool) -> void:
	if tablet_open == opened or site_open:
		return
	tablet_open = opened
	if opened:
		tablet_focus_button.hide()
		tablet_screen.show()
		tablet_screen.mouse_filter = Control.MOUSE_FILTER_STOP
		tablet_container.mouse_filter = Control.MOUSE_FILTER_STOP
		tablet_hud.call("set_focused", true)
		if tablet_zoom_tween and tablet_zoom_tween.is_running():
			tablet_zoom_tween.kill()
		if tablet_room_zoom_tween and tablet_room_zoom_tween.is_running():
			tablet_room_zoom_tween.kill()
		tablet_room_zoom_tween = UIZoom.zoom_towards(
			room,
			tablet_screen.position,
			tablet_screen.size,
			size,
			true
		)
		tablet_zoom_tween = UIZoom.animate_layout(
			tablet_screen,
			Vector4(0.0, 0.0, 1.0, 1.0),
			Vector4.ZERO
		)
		tablet_zoom_tween.finished.connect(_finish_tablet_zoom.bind(true), CONNECT_ONE_SHOT)
	else:
		if tablet_zoom_tween and tablet_zoom_tween.is_running():
			tablet_zoom_tween.kill()
		if tablet_room_zoom_tween and tablet_room_zoom_tween.is_running():
			tablet_room_zoom_tween.kill()
		tablet_container.mouse_filter = Control.MOUSE_FILTER_STOP
		room.show()
		tablet_room_zoom_tween = UIZoom.zoom_towards(
			room,
			tablet_screen.position,
			tablet_screen.size,
			size,
			false
		)
		tablet_zoom_tween = UIZoom.animate_layout(
			tablet_screen,
			_tablet_anchors,
			_tablet_offsets
		)
		tablet_zoom_tween.finished.connect(_finish_tablet_zoom.bind(false), CONNECT_ONE_SHOT)


func _finish_tablet_zoom(opened: bool) -> void:
	if opened:
		room.hide()
		return
	tablet_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tablet_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tablet_hud.call("set_focused", false)
	tablet_focus_button.show()


func _finish_zoom() -> void:
	if site_open:
		# Put the actual shop in the main viewport for normal mouse and keyboard input.
		browser.reparent(open_site, false)
		open_site.show()
		room.hide()
	else:
		tablet_screen.show()
		tablet_focus_button.show()
		monitor.mouse_filter = Control.MOUSE_FILTER_STOP
		monitor.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if site_open:
		_set_site_open(false)
		get_viewport().set_input_as_handled()
	elif tablet_open:
		_set_tablet_open(false)
		get_viewport().set_input_as_handled()
