class_name AdManager
extends Control

enum Pattern { SCATTER, CLUSTER, PILE, SPREAD }

const AD_POOL: Array[Dictionary] = [
	{"title": "CONGRATULATIONS!!", "headline": "YOU WON $1,000,000", "blurb": "You are our 1,000,000th visitor!", "cta": "CLAIM PRIZE", "bg": Color(1.0, 0.92, 0.25), "accent": Color(0.85, 0.05, 0.05)},
	{"title": "HOT SINGLES", "headline": "SINGLE PANTS NEAR YOU", "blurb": "3 pairs are within 2 miles of your location.", "cta": "MEET NOW", "bg": Color(1.0, 0.75, 0.85), "accent": Color(0.8, 0.1, 0.45)},
	{"title": "VIRUS ALERT", "headline": "YOUR PC HAS 37 VIRUSES", "blurb": "Call 1-800-TOTALLY-LEGIT immediately.", "cta": "CLEAN PC", "bg": Color(0.95, 0.95, 0.95), "accent": Color(0.9, 0.1, 0.1)},
	{"title": "DOCTORS HATE HIM", "headline": "ONE WEIRD TRICK", "blurb": "Local man earns $5000/day flipping antiques.", "cta": "LEARN HIS SECRET", "bg": Color(0.75, 0.95, 0.8), "accent": Color(0.1, 0.5, 0.2)},
	{"title": "CRYPTO.EXE", "headline": "BUY $PANTCOIN", "blurb": "Guaranteed 10000% returns. Not financial advice.*", "cta": "INVEST NOW", "bg": Color(0.2, 0.2, 0.3), "accent": Color(0.2, 0.8, 0.5)},
	{"title": "FREE GIFT", "headline": "FREE PHONE!!!", "blurb": "Just pay shipping and handling of $499.", "cta": "GET FREE PHONE", "bg": Color(0.7, 0.85, 1.0), "accent": Color(0.1, 0.3, 0.8)},
	{"title": "LIMITED OFFER", "headline": "99% OFF EVERYTHING", "blurb": "Offer ends in 00:00:09. Hurry!!!", "cta": "SHOP NOW", "bg": Color(1.0, 0.6, 0.2), "accent": Color(0.6, 0.0, 0.0)},
	{"title": "CASINO ROYALE", "headline": "SPIN TO WIN!", "blurb": "Your first 100 spins are free. Your next ones are not.", "cta": "SPIN!", "bg": Color(0.35, 0.05, 0.15), "accent": Color(1.0, 0.8, 0.1)},
	{"title": "LONELY ANTIQUES", "headline": "GRANDMA'S VASE", "blurb": "Not haunted. Probably. Buy today.", "cta": "ADOPT VASE", "bg": Color(0.9, 0.85, 0.7), "accent": Color(0.4, 0.25, 0.1)},
	{"title": "SYSTEM UPDATE", "headline": "UPDATE AVAILABLE", "blurb": "Your browser is 9 years out of date. Click to update.", "cta": "UPDATE", "bg": Color(0.85, 0.9, 1.0), "accent": Color(0.2, 0.2, 0.7)},
]

@export var ad_scene: PackedScene = preload("res://scene/ad_popup.tscn")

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

@export_category("Limits")
@export var max_ads: int = 24
## Keep ads this many pixels away from the edge of the screen.
@export var edge_margin: float = 8.0
## Extra ads spawned next to an ad when the player clicks its bait button.
@export var bait_spawn_count: int = 2

@export_category("Formats")
## Relative chance of each ad shape. BIG gets more likely as the game goes on.
@export var format_weights := {
	AdPopup.Format.WIDE: 4.0, AdPopup.Format.BANNER: 2.0, AdPopup.Format.SQUARE: 3.0,
	AdPopup.Format.SKYSCRAPER: 1.5, AdPopup.Format.BIG: 1.0, AdPopup.Format.TINY: 2.0}

@export_category("Patterns")
## Chance weights at the start of the game and at the end (lerped between).
@export var weights_start := {Pattern.SCATTER: 6.0, Pattern.CLUSTER: 1.0, Pattern.PILE: 0.5, Pattern.SPREAD: 1.0}
@export var weights_end := {Pattern.SCATTER: 2.0, Pattern.CLUSTER: 3.0, Pattern.PILE: 3.0, Pattern.SPREAD: 3.0}
## Max chance (at end of game) that an ad has a delayed close button.
@export_range(0.0, 1.0) var delayed_close_chance_end: float = 0.5

var running := true
var _elapsed := 0.0
var _countdown := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	randomize()
	_countdown = first_ad_delay
	if GameManager.has_signal("game_over"):
		GameManager.game_over.connect(stop)


func _process(delta: float) -> void:
	if not running:
		return
	_elapsed += delta
	_countdown -= delta
	if _countdown <= 0.0:
		_countdown = _next_interval()
		_spawn_burst(_pick_pattern())


func stop() -> void:
	running = false


## 0.0 at the start of the game, 1.0 at the end.
func progress() -> float:
	return clampf(_elapsed / maxf(GameManager.game_duration, 1.0), 0.0, 1.0)


func clear_all() -> void:
	for ad in _get_ads():
		ad.queue_free()


func _next_interval() -> float:
	var base := lerpf(interval_start, interval_end, progress())
	return base * randf_range(1.0 - interval_jitter, 1.0 + interval_jitter)


func _pick_pattern() -> Pattern:
	var p := progress()
	var total := 0.0
	var weights := {}
	for key in weights_start:
		var w := lerpf(weights_start[key], weights_end.get(key, 0.0), p)
		weights[key] = w
		total += w
	var roll := randf() * total
	for key in weights:
		roll -= weights[key]
		if roll <= 0.0:
			return key
	return Pattern.SCATTER


func _pick_format() -> AdPopup.Format:
	var weights := format_weights.duplicate()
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
	for center in _pattern_centers(pattern):
		if not running or not is_inside_tree():
			return
		if _get_ads().size() >= max_ads:
			return
		_spawn_ad_at(center)
		if burst_stagger > 0.0:
			await get_tree().create_timer(burst_stagger).timeout


func _spawn_ad_at(center: Vector2) -> AdPopup:
	var ad: AdPopup = ad_scene.instantiate()
	ad.data = AD_POOL[randi() % AD_POOL.size()]
	ad.format = _pick_format()
	if randf() < delayed_close_chance_end * progress():
		ad.close_delay = randf_range(1.5, 3.5)
	ad.bait_clicked.connect(_on_bait_clicked)
	ad.modulate.a = 0.0
	add_child(ad)  # newest child = drawn on top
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


func _on_bait_clicked(ad: AdPopup) -> void:
	# The player fell for it: more ads right next to the one they clicked.
	var center := ad.position + ad.size / 2.0
	for i in bait_spawn_count:
		if _get_ads().size() >= max_ads:
			return
		_spawn_ad_at(center + Vector2(randf_range(-140.0, 140.0), randf_range(-100.0, 100.0)))
