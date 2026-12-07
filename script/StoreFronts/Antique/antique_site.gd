extends Store

@onready var balance_label: Label = find_child("BalanceLabel", true, false)

func _ready() -> void:
	super._ready()
	if not PlayerStats.money_changed.is_connected(_update_balance):
		PlayerStats.money_changed.connect(_update_balance)
	_update_balance()


func _update_balance() -> void:
	if balance_label == null:
		push_error("Antique store requires a BalanceLabel.")
		return
	balance_label.text = "$%.2f" % PlayerStats.Money
