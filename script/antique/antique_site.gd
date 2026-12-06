extends "res://script/costco.gd"


func _ready() -> void:
	# The estate shop uses fixed prices and the shared purchase handler.
	set_process(false)
	if not PlayerStats.money_changed.is_connected(_update_balance):
		PlayerStats.money_changed.connect(_update_balance)
	_update_balance()
	for card in grid.get_children():
		card.buy_pressed.connect(_on_buy_pressed)


func _update_balance() -> void:
	balance_label.text = "$%.2f" % balance
