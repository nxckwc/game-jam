@tool
class_name ListingCard
extends PanelContainer

signal buy_pressed(card: PanelContainer)
signal resale_price_selected(item: Listing, adjustment_percent: float)

enum Condition { NEW, LIKE_NEW, GOOD, FAIR, POOR }
const CONDITION_NAMES := ["New", "Like new", "Good", "Fair", "Poor"]
const HOVER_SCALE := Vector2(1.08, 1.08)
const HOVER_IMAGE_SCALE := Vector2(1.05, 1.05)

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

@export_group("Sketchy sales tactics")
## Fake "original" price shown crossed out. 0 hides it.
@export var old_price: float = 0.0:
	set(value):
		old_price = value
		_refresh()
## Shows "ONLY N LEFT!". 0 hides it.
@export var stock: int = 0:
	set(value):
		stock = value
		_refresh()
## Text on the pink sticker, e.g. "-99%". Empty hides it.
@export var badge_text: String = "":
	set(value):
		badge_text = value
		_refresh()
## Resting tilt of the card in degrees.
@export var base_rotation: float = 0.0:
	set(value):
		base_rotation = value
		rotation_degrees = value

@export_group("Details (shown on hover)")
@export var seller_name: String = "Unknown seller"
@export var condition: Condition = Condition.GOOD
@export_multiline var description: String = ""

@onready var button: Button = $Content/ItemButton
@onready var name_label: Label = $Content/ItemName
@onready var old_price_label: RichTextLabel = $Content/InfoRow/OldPrice
@onready var stock_label: Label = $Content/InfoRow/StockLabel
@onready var price_label: Label = $Content/BottomRow/PriceTag/ItemPrice
@onready var buy_button: Button = $Content/BottomRow/BuyButton
@onready var badge: PanelContainer = $Overlay/Badge
@onready var badge_label: Label = $Overlay/Badge/BadgeLabel
@onready var buyer_warning: VBoxContainer = $Content/BuyerWarning
@onready var warning_label: Label = $Content/BuyerWarning/WarningLabel
@onready var warning_progress: ProgressBar = $Content/BuyerWarning/ProgressBar

var sold := false

var _can_be_purchased := true
var _is_owned_inventory_item := false
var _owned_listing: Listing
var _warning_remaining: float = 0.0
var _warning_buyer_name: String = ""
var _warning_quantity: int = 0
var _hovered := false
var _tween: Tween
var _pulse: Tween
var _tip: PanelContainer
var _tip_title: Label
var _tip_price: Label
var _tip_seller: Label
var _tip_condition: Label
var _tip_desc: Label
var _tip_warn: Label

func _ready() -> void:
	rotation_degrees = base_rotation
	pivot_offset = size / 2.0
	resized.connect(func(): pivot_offset = size / 2.0)
	_refresh()
	if not Engine.is_editor_hint():
		if _can_be_purchased:
			buy_button.pressed.connect(func(): buy_pressed.emit(self))
			_start_pulse()
		else:
			buy_button.disabled = true
			if not _is_owned_inventory_item:
				buy_button.text = "YOUR LISTING"
		_build_tooltip()

func _refresh() -> void:
	# Setters can run before the node is in the tree.
	if not is_node_ready():
		return
	button.icon = item_texture
	name_label.text = item_name
	price_label.text = "$" + String.num(item_price)
	old_price_label.visible = old_price > 0.0
	old_price_label.text = "[s]$%s[/s]" % String.num(old_price)
	stock_label.visible = stock > 0 and not sold
	if _is_owned_inventory_item:
		stock_label.text = "OWNED: %d" % stock
	else:
		stock_label.text = "LAST ONE!!!" if stock == 1 else "ONLY %d LEFT!" % stock
	badge.visible = badge_text != ""
	badge_label.text = badge_text

# ---- Called by the shop ----

func configure_for_player_inventory(item: Listing, price_tiers: Array[Dictionary]) -> void:
	_owned_listing = item
	_is_owned_inventory_item = true
	_can_be_purchased = false
	item_texture = item.item_texture
	item_name = item.item_name
	item_price = item.purchase_price
	stock = item.quantity
	badge_text = "BASE"
	seller_name = "Your inventory"
	description = item.item_description
	condition = condition_from_quality(item.item_quality)

	var buy_button_node := get_node("Content/BottomRow/BuyButton") as Button
	buy_button_node.hide()
	if _pulse != null:
		_pulse.kill()
	var tier_grid := GridContainer.new()
	tier_grid.name = "PriceTiers"
	tier_grid.columns = 3
	tier_grid.add_theme_constant_override("h_separation", 4)
	tier_grid.add_theme_constant_override("v_separation", 4)
	get_node("Content").add_child(tier_grid)

	for tier: Dictionary in price_tiers:
		var price_button := Button.new()
		price_button.text = "%s\n$%s" % [
			tier.label,
			String.num(float(tier.price), 2)
		]
		price_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		price_button.custom_minimum_size.y = 44.0
		price_button.pressed.connect(
			_on_resale_button_pressed.bind(float(tier.adjustment_percent))
		)
		tier_grid.add_child(price_button)

func configure_as_player_listing() -> void:
	_can_be_purchased = false
	if not is_node_ready():
		return

	buy_button.disabled = true
	buy_button.text = "YOUR LISTING"
	if _pulse != null:
		_pulse.kill()

func _on_resale_button_pressed(adjustment_percent: float) -> void:
	resale_price_selected.emit(_owned_listing, adjustment_percent)

static func condition_from_quality(quality: Item.ItemQuality) -> Condition:
	match quality:
		Item.ItemQuality.MINT:
			return Condition.NEW
		Item.ItemQuality.GOOD:
			return Condition.GOOD
		Item.ItemQuality.FAIR:
			return Condition.FAIR
		Item.ItemQuality.POOR:
			return Condition.POOR
	return Condition.GOOD

func mark_sold() -> void:
	clear_buyer_warning()
	sold = true
	buy_button.disabled = true
	buy_button.text = "SOLD OUT"
	stock_label.visible = false
	badge.visible = false
	modulate = Color(0.65, 0.65, 0.65)
	if _pulse:
		_pulse.kill()
	buy_button.scale = Vector2.ONE

func mark_available() -> void:
	clear_buyer_warning()
	sold = false
	buy_button.disabled = false
	buy_button.text = "Buy"
	modulate = Color.WHITE
	_refresh()
	_start_pulse()

func show_buyer_warning(buyer_name: String, quantity: int, countdown: float) -> void:
	_warning_remaining = maxf(countdown, 0.01)
	_warning_buyer_name = buyer_name
	_warning_quantity = quantity
	warning_progress.max_value = _warning_remaining
	warning_progress.value = _warning_remaining
	warning_label.text = _buyer_warning_text(_warning_remaining)
	buyer_warning.visible = true

func clear_buyer_warning() -> void:
	_warning_remaining = 0.0
	_warning_buyer_name = ""
	_warning_quantity = 0
	buyer_warning.visible = false

func update_buyer_warning_quantity(quantity: int) -> void:
	if _warning_remaining <= 0.0:
		return
	_warning_quantity = quantity
	warning_label.text = _buyer_warning_text(_warning_remaining)

func shake() -> void:
	# "Can't afford it" wiggle.
	var t := create_tween()
	for angle in [-5.0, 5.0, -4.0, 4.0, 0.0]:
		t.tween_property(self, "rotation_degrees", base_rotation + angle, 0.05)

# ---- Buy button pulse ----

func _start_pulse() -> void:
	await get_tree().create_timer(randf() * 0.8).timeout
	if sold or not _can_be_purchased:
		return
	buy_button.pivot_offset = buy_button.size / 2.0
	_pulse = create_tween().set_loops()
	_pulse.tween_property(buy_button, "scale", Vector2(1.08, 1.08), 0.35).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(buy_button, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_SINE)

# ---- Hover tooltip ----

func _build_tooltip() -> void:
	_tip = PanelContainer.new()
	_tip.top_level = true          # position in screen space, not inside the grid
	_tip.z_index = 100
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.custom_minimum_size = Vector2(260, 0)

	_tip.theme_type_variation = &"ListingHoverPanel"
	add_child(_tip)

	var box := VBoxContainer.new()
	box.theme_type_variation = &"ListingHoverRows"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_child(box)

	_tip_warn = _make_label(box, &"ListingHoverWarning")
	_tip_title = _make_label(box, &"ListingHoverTitle")
	_tip_price = _make_label(box, &"ListingHoverPrice")
	_tip_seller = _make_label(box, &"ListingHoverMeta")
	_tip_condition = _make_label(box, &"ListingHoverMeta")
	_tip_desc = _make_label(box, &"ListingHoverDescription")
	# Measure the first line using the active theme's horizontal panel margins.
	var padding := _tip.get_theme_stylebox(&"panel").get_minimum_size().x
	_tip_desc.size.x = maxf(1.0, _tip.custom_minimum_size.x - padding)
	_tip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.minimum_size_changed.connect(_tip.reset_size)

func _make_label(parent: Node, variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

## True when a popup ad is on top of the mouse, so the card underneath shouldn't react.
func _covered_by_ad() -> bool:
	var c: Control = get_viewport().gui_get_hovered_control()
	while c != null:
		if c.is_in_group(&"ad_popup"):
			return true
		c = c.get_parent() as Control
	return false

func _process(_delta: float) -> void:
	_update_buyer_warning(_delta)
	if _tip == null:
		return

	# Flashing stock warning.
	var t := Time.get_ticks_msec() / 1000.0
	stock_label.modulate.a = 0.45 + 0.55 * absf(sin(t * 5.0))

	var mouse := get_global_mouse_position()
	# Hit-test in the card's own (rotated/scaled) space.
	var local := get_global_transform().affine_inverse() * mouse
	var hovering := is_visible_in_tree() and not _covered_by_ad() and Rect2(Vector2.ZERO, size).has_point(local)
	_set_hovered(hovering)
	if not hovering:
		_tip.visible = false
		return

	if not _tip.visible:
		_tip_warn.visible = not _is_owned_inventory_item and stock > 0 and not sold
		_tip_warn.text = "!!! SELLING FAST !!!"
		_tip_title.text = item_name
		_tip_price.text = "$" + String.num(item_price)
		_tip_seller.text = "Seller: %s (VERIFIED*)" % seller_name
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
	_tip.global_position = pos.clamp(Vector2.ZERO, (screen - _tip.size).max(Vector2.ZERO))

func _update_buyer_warning(delta: float) -> void:
	if _warning_remaining <= 0.0:
		return

	_warning_remaining = maxf(0.0, _warning_remaining - delta)
	warning_progress.value = _warning_remaining
	warning_label.text = _buyer_warning_text(_warning_remaining)

func _buyer_warning_text(seconds_remaining: float) -> String:
	if seconds_remaining <= 0.0:
		return "%s is buying now!" % _warning_buyer_name
	return "%s will buy %d in %.1fs" % [
		_warning_buyer_name,
		_warning_quantity,
		seconds_remaining
	]

func _set_hovered(value: bool) -> void:
	if value == _hovered:
		return
	_hovered = value
	# Straighten up and pop forward, drawn above neighbours.
	pivot_offset = size / 2.0
	button.pivot_offset = button.size / 2.0
	z_index = 10 if value else 0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", HOVER_SCALE if value else Vector2.ONE, 0.15)
	_tween.tween_property(self, "rotation_degrees", 0.0 if value else base_rotation, 0.15)
	_tween.tween_property(button, "scale", HOVER_IMAGE_SCALE if value else Vector2.ONE, 0.15)
