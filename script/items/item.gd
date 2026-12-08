class_name Item
extends Resource

enum ItemCategory { ANTIQUE, COLLECTIBLES, RARE_GEMS, ELECTRONICS, CLOTHING, ALL }
enum ItemQuality { MINT, GOOD, FAIR, POOR }

const QUALITY_MULT := {
	Item.ItemQuality.MINT: 1.5,
	Item.ItemQuality.GOOD: 1.0,
	Item.ItemQuality.FAIR: 0.7,
	Item.ItemQuality.POOR: 0.4,
}

@export_category("Item Visuals")
@export var item_name: String
@export_multiline var item_description: String
@export var item_texture: Texture2D

@export_category("Item Stats")
@export var item_category: ItemCategory = ItemCategory.ALL
@export var item_quality: ItemQuality = ItemQuality.MINT
@export var item_base_value: int
