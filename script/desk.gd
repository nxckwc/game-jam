extends Control

const UIZoom = preload("res://script/UI/ui_zoom.gd")

@onready var room: AspectRatioContainer = $Room
@onready var monitor: TextureButton = $Room/Artwork/Monitor
@onready var browser: Control = $PageViewport/Browser  # tabs + ad layer, moved together
@onready var open_site: Control = $OpenSite
@onready var page_view: SubViewport = $PageViewport
@onready var tablet_container: SubViewportContainer = $TabletViewportContainer
@onready var tablet_viewport: SubViewport = $TabletViewportContainer/TabletViewport

var site_open := false
var zoom_tween: Tween


func _ready() -> void:
	monitor.pressed.connect(_set_site_open.bind(true))
	resized.connect(_size_preview)
	tablet_container.resized.connect(_size_tablet_viewport)
	monitor.texture_normal = page_view.get_texture()
	_size_preview()
	monitor.grab_focus()


func _size_preview() -> void:
	page_view.size = Vector2i(size.round()).max(Vector2i(2, 2))
	_size_tablet_viewport()


func _size_tablet_viewport() -> void:
	tablet_viewport.size = Vector2i(tablet_container.size.round()).max(Vector2i(2, 2))


func _set_site_open(opened: bool) -> void:
	if site_open == opened:
		return
	site_open = opened
	if opened:
		tablet_container.hide()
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

func _finish_zoom() -> void:
	if site_open:
		# Put the actual shop in the main viewport for normal mouse and keyboard input.
		browser.reparent(open_site, false)
		open_site.show()
		room.hide()
	else:
		tablet_container.show()
		monitor.mouse_filter = Control.MOUSE_FILTER_STOP
		monitor.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if site_open:
		_set_site_open(false)
		get_viewport().set_input_as_handled()
