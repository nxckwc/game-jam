class_name AdPopup
extends PanelContainer
## One annoying popup ad. Built from a data Dictionary (see AdManager.AD_POOL).
## Set `data` BEFORE add_child() so _ready() can apply it.

enum Format { WIDE, BANNER, SQUARE, SKYSCRAPER, BIG, TINY }

## w = base width, vertical = stack text above button, head/blurb/cta = font sizes,
## cta_w = button width (side-by-side layouts only).
const FORMATS := {
	Format.WIDE: {"w": 300, "vertical": false, "head": 20, "blurb": 13, "cta": 15, "cta_w": 110, "show_blurb": true},
	Format.BANNER: {"w": 340, "vertical": false, "head": 17, "blurb": 12, "cta": 14, "cta_w": 130, "show_blurb": false},
	Format.SQUARE: {"w": 250, "vertical": true, "head": 24, "blurb": 14, "cta": 16, "cta_w": 0, "show_blurb": true},
	Format.SKYSCRAPER: {"w": 170, "vertical": true, "head": 20, "blurb": 13, "cta": 14, "cta_w": 0, "show_blurb": true},
	Format.BIG: {"w": 460, "vertical": true, "head": 34, "blurb": 16, "cta": 20, "cta_w": 0, "show_blurb": true},
	Format.TINY: {"w": 230, "vertical": false, "head": 14, "blurb": 11, "cta": 12, "cta_w": 80, "show_blurb": false},
}

signal closed(ad: AdPopup)
## Fired when the player clicks the ad body and its outcome runs (see AdData.apply_outcome).
## `result` always has a "type" key (an AdData.Outcome value).
signal outcome_triggered(ad: AdPopup, result: Dictionary)

## From AdData.to_dict(). data.outcome holds this ad's rolled outcome.
var data: Dictionary = {}
var format: Format = Format.WIDE
## Seconds before the close button works (it shows a countdown meanwhile).
var close_delay: float = 0.0

var _closing := false
var _dragging := false
var _drag_offset := Vector2.ZERO

@onready var _title_bar: PanelContainer = $Content/TitleBar
@onready var _title_label: Label = $Content/TitleBar/Row/TitleLabel
@onready var _close_button: Button = $Content/TitleBar/Row/CloseButton
@onready var _body: BoxContainer = $Content/Body
@onready var _text: VBoxContainer = $Content/Body/Text
@onready var _headline: Label = $Content/Body/Text/Headline
@onready var _blurb: Label = $Content/Body/Text/Blurb
@onready var _cta: Button = $Content/Body/CtaButton
@onready var _image: TextureRect = $Content/Body/Image

func _ready() -> void:
	z_index = 200  # above the shop cards' hover z_index (10) and tooltips (100)
	add_to_group(&"ad_popup")
	var bg: Color = data.get("bg", Color(1, 0.9, 0.2))
	var accent: Color = data.get("accent", Color(0.8, 0.05, 0.05))

	var panel := StyleBoxFlat.new()
	panel.bg_color = bg
	panel.set_border_width_all(3)
	panel.border_color = Color(0.07, 0.07, 0.07)
	panel.set_corner_radius_all(4)
	panel.set_content_margin_all(6)
	panel.shadow_size = 6
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_offset = Vector2(4, 5)
	add_theme_stylebox_override("panel", panel)

	var bar := StyleBoxFlat.new()
	bar.bg_color = accent
	bar.content_margin_left = 8
	bar.content_margin_right = 4
	bar.content_margin_top = 3
	bar.content_margin_bottom = 3
	_title_bar.add_theme_stylebox_override("panel", bar)

	_title_label.text = data.get("title", "SPONSORED")
	_headline.text = data.get("headline", "YOU WON!!!")
	_blurb.text = data.get("blurb", "Click now!")
	_cta.text = data.get("cta", "CLAIM NOW")

	_headline.add_theme_color_override("font_color", accent)
	_blurb.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))

	_title_bar.gui_input.connect(_on_title_input)
	_apply_format()

	_close_button.pressed.connect(_on_close_pressed)
	_cta.pressed.connect(_on_body_clicked)

	_refresh_close_button()
	set_process(close_delay > 0.0)


func _apply_format() -> void:
	var f: Dictionary = FORMATS[format]
	var width: float = roundf(f.w * randf_range(0.92, 1.12))
	var vertical: bool = f.vertical
	var text_width: float = width - 12.0
	var body_texture := data.get("body_texture") as Texture2D

	if body_texture != null:
		_apply_image_format(body_texture, width)
		return

	custom_minimum_size = Vector2(width, 0)

	_body.vertical = vertical
	_cta.hide()

	# Use the full available width since CTA is hidden.
	_text.custom_minimum_size = Vector2(text_width, 0)

	# Establish the wrapping width without limiting height.
	_headline.custom_maximum_size = Vector2(text_width, -1)
	_blurb.custom_maximum_size = Vector2(text_width, -1)

	_headline.custom_minimum_size = Vector2(text_width, 0)
	_blurb.custom_minimum_size = Vector2(text_width, 0)

	var align := HORIZONTAL_ALIGNMENT_CENTER if vertical else HORIZONTAL_ALIGNMENT_LEFT

	_headline.horizontal_alignment = align
	_blurb.horizontal_alignment = align

	_headline.add_theme_font_size_override("font_size", f.head)
	_blurb.add_theme_font_size_override("font_size", f.blurb)
	_cta.add_theme_font_size_override("font_size", f.cta)

	_blurb.visible = f.show_blurb

func _apply_image_format(
	texture: Texture2D,
	width: float
) -> void:
	_text.hide()
	_cta.hide()

	_body.vertical = true

	$Content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var texture_width := maxf(float(texture.get_width()), 1.0)
	var aspect_ratio := float(texture.get_height()) / texture_width

	var image_width := width - 12.0
	var image_height := image_width * aspect_ratio

	custom_minimum_size = Vector2(width, 0)

	_image.texture = texture
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	_image.custom_minimum_size = Vector2(
		image_width,
		image_height
	)

	_image.show()
	
func _process(delta: float) -> void:
	close_delay = maxf(close_delay - delta, 0.0)
	_refresh_close_button()
	if close_delay <= 0.0:
		set_process(false)


func _refresh_close_button() -> void:
	if close_delay > 0.0:
		_close_button.disabled = true
		_close_button.text = str(ceili(close_delay))
	else:
		_close_button.disabled = false
		_close_button.text = "X"


## Pop-in animation. Call after the ad has been sized and positioned.
func appear() -> void:
	SFX.play(&"ui_popup", true)
	pivot_offset = size / 2.0
	scale = Vector2(0.4, 0.4)
	modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.1)


func _on_body_clicked() -> void:
	var rolled: Dictionary = data.get("outcome", {})

	if _closing or rolled.is_empty():
		return

	var result := AdData.apply_outcome(
		rolled, self, get_parent()
	)

	match result.get("type"):
		AdData.Outcome.MONEY_REWARD:
			SFX.play(&"money_earn")

		AdData.Outcome.ITEM_REWARD:
			if result.get("quantity", 0) > 0:
				SFX.play(&"item_receive")
			else:
				SFX.play(&"ui_error")

		AdData.Outcome.SCAM:
			SFX.play(&"money_lose")

		AdData.Outcome.BAIT:
			SFX.play(&"ui_click")

	outcome_triggered.emit(self, result)

	if rolled.get("close_on_click", false):
		close(true)

func _on_close_pressed() -> void:
	close()


## Closes the ad with the shrink animation. force = ignore the delayed-close countdown.
func close(force: bool = false) -> void:
	if _closing or (close_delay > 0.0 and not force):
		return
	_closing = true
	closed.emit(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2(0.6, 0.6), 0.12)
	tween.tween_property(self, "modulate:a", 0.0, 0.12)
	tween.chain().tween_callback(queue_free)


## Clicking anywhere on an ad raises it above the others.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		move_to_front()


## Hold left click on the top bar to drag the ad around.
func _on_title_input(event: InputEvent) -> void:
	if _closing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if _dragging:
			move_to_front()
			_drag_offset = get_parent_control().get_local_mouse_position() - position
	elif event is InputEventMouseMotion and _dragging:
		var parent := get_parent_control()
		var target := parent.get_local_mouse_position() - _drag_offset
		# Keep a chunk of the title bar on screen so it can't be lost.
		position = Vector2(
			clampf(target.x, 60.0 - size.x, parent.size.x - 60.0),
			clampf(target.y, 0.0, parent.size.y - 30.0))


func is_closing() -> bool:
	return _closing
