@tool
extends PanelContainer

enum Condition { NEW, LIKE_NEW, GOOD, FAIR, POOR }
const CONDITION_NAMES := ["New", "Like new", "Good", "Fair", "Poor"]

@export var item_texture: Texture2D:
	set(value):
		item_texture = value
		_refresh()

@export var item_name: String = "Item":
	set(value):
		item_name = value
		_refresh()

@export var item_price: float = 0.0:
	set(value):
		item_price = value
		_refresh()

@export_group("Details (shown on hover)")
@export var seller_name: String = "Unknown seller"
@export var condition: Condition = Condition.GOOD
@export_multiline var description: String = ""

@onready var button: Button = $Content/ItemButton
@onready var name_label: Label = $Content/ItemName
@onready var price_label: Label = $Content/ItemPrice

var _tip: PanelContainer
var _tip_title: Label
var _tip_price: Label
var _tip_seller: Label
var _tip_condition: Label
var _tip_desc: Label

func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		_build_tooltip()

func _refresh() -> void:
	# Setters can run before the node is in the tree.
	if not is_node_ready():
		return
	button.icon = item_texture
	name_label.text = item_name
	price_label.text = "$%s" % item_price

func _build_tooltip() -> void:
	_tip = PanelContainer.new()
	_tip.top_level = true          # position in screen space, not inside the grid
	_tip.z_index = 100
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.custom_minimum_size = Vector2(240, 0)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.11, 0.15, 0.97)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 10
	_tip.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_child(box)

	_tip_title = _make_label(box, 18, Color.WHITE)
	_tip_price = _make_label(box, 22, Color(1, 0.35, 0.45))
	_tip_seller = _make_label(box, 14, Color(0.75, 0.78, 0.85))
	_tip_condition = _make_label(box, 14, Color(0.75, 0.78, 0.85))
	_tip_desc = _make_label(box, 14, Color(0.6, 0.63, 0.7))
	_tip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	add_child(_tip)

func _make_label(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _process(_delta: float) -> void:
	if _tip == null:
		return
	var mouse := get_global_mouse_position()
	var hovering := is_visible_in_tree() and get_global_rect().has_point(mouse)
	if not hovering:
		_tip.visible = false
		return

	if not _tip.visible:
		_tip_title.text = item_name
		_tip_price.text = "$%s" % item_price
		_tip_seller.text = "Seller: %s" % seller_name
		_tip_condition.text = "Condition: %s" % CONDITION_NAMES[condition]
		_tip_desc.text = description
		_tip_desc.visible = description != ""
		_tip.reset_size()
		_tip.visible = true

	# Follow the mouse, flipping to the other side near screen edges.
	var screen := get_viewport_rect().size
	var pos := mouse + Vector2(18, 18)
	if pos.x + _tip.size.x > screen.x:
		pos.x = mouse.x - _tip.size.x - 18
	if pos.y + _tip.size.y > screen.y:
		pos.y = mouse.y - _tip.size.y - 18
	_tip.global_position = pos
