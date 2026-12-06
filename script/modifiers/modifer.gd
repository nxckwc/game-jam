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
@export var base_value_modifier: int
@export var min_value_modifier: float = 1
@export var max_value_modifier: float = 1.5