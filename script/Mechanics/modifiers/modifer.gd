class_name Modifier
extends Resource

@export_category("Modifier Info")
@export var modifier_name: String
@export_multiline var modifier_description: String

@export_category("Modifer Stats")
@export var duaration: float
@export var priority: int
@export var modifier_category: Item.ItemCategory = Item.ItemCategory.ALL

@export_category("Modifier Price Range")
@export var min_value_modifier: float = 1
@export var max_value_modifier: float = 1.5

@export_category("Modifier News")
@export var news_item: Item
@export var news_texture: Texture2D
@export var voiceline: AudioStream
@export var end_voiceline: AudioStream

@export_category("Site Blackout")
@export var blackout_sites: Array[StringName] = []

var _active_price_multiplier: float = 1.0

func begin_effect() -> void:
	_active_price_multiplier = randf_range(min_value_modifier, max_value_modifier)

func apply(_item: Item, current_price: float) -> float:
	return current_price * _active_price_multiplier

func get_news_texture() -> Texture2D:
	if news_texture != null:
		return news_texture

	return news_item.item_texture if news_item != null else null

func get_voiceline(started: bool) -> AudioStream:
	return voiceline if started else end_voiceline

func get_voiceline_length(started: bool) -> float:
	var stream := get_voiceline(started)
	return stream.get_length() if stream != null else 0.0

func blocks_site(site_id: StringName) -> bool:
	return blackout_sites.has(site_id)
	
