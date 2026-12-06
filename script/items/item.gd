class_name Item
extends Resource

enum ItemCategory { ANTIQUE, COLLECTIBLES, RARE_GEMS, ELECTRONICS, CLOTHING }
enum ItemQuality { MINT, GOOD, FAIR, POOR }

@export_category("Item Visuals")
@export var item_name: String
@export_multiline var item_description: String

@export_category("Item Stats")
@export var item_category: ItemCategory = ItemCategory.ANTIQUE
@export var item_quality: ItemQuality = ItemQuality.MINT
@export var item_base_value: int
