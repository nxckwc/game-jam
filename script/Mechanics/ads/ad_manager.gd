class_name AdManager
extends Control

enum Pattern { SCATTER, CLUSTER, PILE, SPREAD }

## Forwarded from every popup, so other systems connect here once instead of to each ad.
## `result` always has a "type" key (an AdData.Outcome value).
signal ad_outcome_triggered(result: Dictionary)

const DEFAULT_AD_SCENE := "res://scene/Mechanics/ads/ad_popup.tscn"

## Left empty = DEFAULT_AD_SCENE, loaded in _ready (not preloaded, to avoid a circular load).
@export var ad_scene: PackedScene

@export_category("Ads")
## All possible ads. Click "Add Element" and pick "New AdData" (or drag in a saved .tres).
## Each AdData sets its own Outcome (bait / reward / scam) and spawn_weight.
@export var ad_pool: Array[AdData] = []
## Show "DEBUG: REWARD X" style headlines so special ads stick out. Turn off once they have real art.
@export var show_debug_labels: bool = true

@export_category("Timing")
## Seconds before the very first ad.
@export var first_ad_delay: float = 6.0
## Seconds between spawns at the start of the game.
@export var interval_start: float = 12.0
## Seconds between spawns at the end of the game.
@export var interval_end: float = 3.0
## Random +/- fraction applied to every interval so it isn't predictable.
@export_range(0.0, 0.9) var interval_jitter: float = 0.35
## Delay between ads inside one burst (so they pop in one after another).
@export var burst_stagger: float = 0.12
## How often ads respawn. 0 = ads OFF, 1 = normal timing, 2 = twice as often, 0.5 = half as often.
## Change at runtime with set_spawn_rate_scale() (e.g. from a modifier).
@export_range(0.0, 5.0, 0.05, "or_greater") var spawn_rate_scale: float = 1.0

@export_category("Limits")
@export var max_ads: int = 24
## Most ads a single burst can spawn, whatever the pattern rolls (Cluster 3-5, Pile 4-6, Spread 2-4).
@export_range(1, 10, 1, "or_greater") var max_ads_per_burst: int = 6
## Keep ads this many pixels away from the edge of the screen.
@export var edge_margin: float = 8.0

@export_category("Format weights")
## Relative chance of each ad shape. BIG gets more likely as the game goes on.
@export var weight_wide: float = 4.0
@export var weight_banner: float = 2.0
@export var weight_square: float = 3.0
@export var weight_skyscraper: float = 1.5
@export var weight_big: float = 1.0
@export var weight_tiny: float = 2.0

@export_category("Pattern weights")
## Chance weights of each spawn pattern at the start of the game and at the end (lerped between).
@export_group("Start of game")
@export var start_scatter: float = 6.0
@export var start_cluster: float = 1.0
@export var start_pile: float = 0.5
@export var start_spread: float = 1.0
@export_group("End of game")
@export var end_scatter: float = 2.0
@export var end_cluster: float = 3.0
@export var end_pile: float = 3.0
@export var end_spread: float = 3.0
@export_group("")

@export_category("Delayed close")
## Max chance (at end of game) that an ad has a delayed close button.
@export_range(0.0, 1.0) var delayed_close_chance_end: float = 0.5

var running := true
var _elapsed := 0.0
var _countdown := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	randomize()
	if ad_scene == null:
		ad_scene = load(DEFAULT_AD_SCENE) as PackedScene
	_countdown = first_ad_delay
	if _valid_ads().is_empty():
		push_warning("AdManager: ad_pool is empty, no ads will spawn. Add AdData elements in the inspector.")
	if GameManagerScene.has_signal("game_over"):
		GameManagerScene.game_over.connect(stop)


func _process(delta: float) -> void:
	if not running:
		return
	_elapsed += delta
	if spawn_rate_scale <= 0.0:
		return  # ads are off: the countdown pauses until the scale goes back up
	_countdown -= delta
	if _countdown <= 0.0:
		_countdown = _next_interval()
		_spawn_burst(_pick_pattern())


func stop() -> void:
	running = false


## 0 turns ads off, 1 is normal, higher spawns more often. Safe to call any time.
func set_spawn_rate_scale(value: float) -> void:
	var was_off := spawn_rate_scale <= 0.0
	spawn_rate_scale = maxf(value, 0.0)
	# Coming back from OFF: don't wait out a full interval before the next ad.
	if was_off and spawn_rate_scale > 0.0:
		_countdown = minf(_countdown, _next_interval())


## 0.0 at the start of the game, 1.0 at the end.
func progress() -> float:
	return clampf(_elapsed / maxf(GameManagerScene.game_duration, 1.0), 0.0, 1.0)


func clear_all() -> void:
	for ad in _get_ads():
		ad.queue_free()


func _next_interval() -> float:
	var base := lerpf(interval_start, interval_end, progress())
	return base * randf_range(1.0 - interval_jitter, 1.0 + interval_jitter) / maxf(spawn_rate_scale, 0.01)


func _pick_pattern() -> Pattern:
	var p := progress()
	var total := 0.0
	var weights_start := {Pattern.SCATTER: start_scatter, Pattern.CLUSTER: start_cluster,
		Pattern.PILE: start_pile, Pattern.SPREAD: start_spread}
	var weights_end := {Pattern.SCATTER: end_scatter, Pattern.CLUSTER: end_cluster,
		Pattern.PILE: end_pile, Pattern.SPREAD: end_spread}
	var weights := {}
	for key in weights_start:
		var w := lerpf(weights_start[key], weights_end[key], p)
		weights[key] = w
		total += w
	var roll := randf() * total
	for key in weights:
		roll -= weights[key]
		if roll <= 0.0:
			return key
	return Pattern.SCATTER


func _pick_format() -> AdPopup.Format:
	var weights := {
		AdPopup.Format.WIDE: weight_wide, AdPopup.Format.BANNER: weight_banner,
		AdPopup.Format.SQUARE: weight_square, AdPopup.Format.SKYSCRAPER: weight_skyscraper,
		AdPopup.Format.BIG: weight_big, AdPopup.Format.TINY: weight_tiny}
	weights[AdPopup.Format.BIG] = float(weights[AdPopup.Format.BIG]) * lerpf(0.5, 2.5, progress())
	var total := 0.0
	for key in weights:
		total += float(weights[key])
	var roll := randf() * total
	for key in weights:
		roll -= float(weights[key])
		if roll <= 0.0:
			return key
	return AdPopup.Format.WIDE


## Weighted pick from the ad pool using each AdData's spawn_weight.
func _pick_ad_data(pool: Array[AdData]) -> AdData:
	var total := 0.0
	for entry in pool:
		total += entry.spawn_weight
	var roll := randf() * total
	for entry in pool:
		roll -= entry.spawn_weight
		if roll <= 0.0:
			return entry
	return pool.back()


## Ignores empty (null) slots and ads with spawn_weight 0.
func _valid_ads() -> Array[AdData]:
	var result: Array[AdData] = []
	for entry in ad_pool:
		if entry != null and entry.spawn_weight > 0.0:
			result.append(entry)
	return result


func _get_ads() -> Array[AdPopup]:
	var ads: Array[AdPopup] = []
	for child in get_children():
		if child is AdPopup and not child.is_closing():
			ads.append(child)
	return ads


# --- Spawn patterns --------------------------------------------------------------------------

## Returns the CENTER points for each ad of a pattern, in layer coordinates.
func _pattern_centers(pattern: Pattern) -> Array[Vector2]:
	var centers: Array[Vector2] = []
	match pattern:
		Pattern.SCATTER:
			centers.append(_random_point())
		Pattern.CLUSTER:
			# Close to each other, partly overlapping.
			var anchor := _random_point()
			for i in randi_range(3, 5):
				centers.append(anchor + Vector2(randf_range(-110.0, 110.0), randf_range(-80.0, 80.0)))
		Pattern.PILE:
			# Stacked almost exactly on top of each other, like a deck of cards.
			var anchor := _random_point()
			var step := Vector2(randf_range(10.0, 18.0), randf_range(10.0, 18.0))
			for i in randi_range(4, 6):
				centers.append(anchor + step * i)
		Pattern.SPREAD:
			# Far apart: each one in its own cell of a 3x2 grid.
			var cells: Array[Vector2i] = []
			for cx in 3:
				for cy in 2:
					cells.append(Vector2i(cx, cy))
			cells.shuffle()
			var cell_size := size / Vector2(3.0, 2.0)
			for i in randi_range(2, 4):
				var cell := Vector2(cells[i])
				centers.append(cell * cell_size + Vector2(randf(), randf()) * cell_size)
	return centers


func _random_point() -> Vector2:
	return Vector2(randf_range(0.1, 0.9) * size.x, randf_range(0.1, 0.9) * size.y)


func _spawn_burst(pattern: Pattern) -> void:
	var centers := _pattern_centers(pattern)
	if centers.size() > max_ads_per_burst:
		centers.resize(max_ads_per_burst)
	for center in centers:
		if not running or not is_inside_tree():
			return
		if _get_ads().size() >= max_ads:
			return
		_spawn_ad_at(center)
		if burst_stagger > 0.0:
			await get_tree().create_timer(burst_stagger).timeout


func _spawn_ad_at(center: Vector2) -> AdPopup:
	var pool := _valid_ads()
	if pool.is_empty():
		return null
	var ad: AdPopup = ad_scene.instantiate()
	ad.data = _pick_ad_data(pool).to_dict()
	if show_debug_labels:
		var debug_text := AdData.get_debug_text(ad.data.outcome)

		if not debug_text.is_empty():
			ad.data["headline"] = debug_text

			if ad.data.get("body_texture") != null:
				ad.tooltip_text = debug_text
	ad.format = _pick_format()
	if randf() < delayed_close_chance_end * progress():
		ad.close_delay = randf_range(1.5, 3.5)
	ad.outcome_triggered.connect(_on_ad_outcome_triggered)
	ad.modulate.a = 0.0
	add_child(ad)  # newest child = drawn on top
	_make_ad_clickable(ad)
	# Wait one frame so the wrapping labels get a width, THEN shrink to the real
	# minimum size (otherwise the ad stays stretched tall).
	await get_tree().process_frame
	if not is_instance_valid(ad):
		return ad
	ad.reset_size()
	var top_left := center - ad.size / 2.0
	var max_pos := size - ad.size - Vector2(edge_margin, edge_margin)
	ad.position = Vector2(
		clampf(top_left.x, edge_margin, maxf(max_pos.x, edge_margin)),
		clampf(top_left.y, edge_margin, maxf(max_pos.y, edge_margin)))
	ad.appear()
	return ad


## No visible button: clicking the body of the ad (not the title bar / X) counts as
## pressing the old CTA button, which runs the ad's outcome (bait, reward, scam...).
func _make_ad_clickable(ad: AdPopup) -> void:
	var button := ad.get_node_or_null("Content/Body/CtaButton") as Button
	if button == null:
		return
	button.visible = false
	ad.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ad.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			button.pressed.emit())


func _on_ad_outcome_triggered(_ad: AdPopup, result: Dictionary) -> void:
	ad_outcome_triggered.emit(result)


## Spawns `count` ads around `ad` (used by BAIT ads). Still respects max_ads.
func spawn_ads_near(ad: AdPopup, count: int) -> void:
	var center := ad.position + ad.size / 2.0
	for i in count:
		if _get_ads().size() >= max_ads:
			return
		_spawn_ad_at(center + Vector2(randf_range(-140.0, 140.0), randf_range(-100.0, 100.0)))
