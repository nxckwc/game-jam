extends Store

var _balance_label: Label

func _ready() -> void:
	super._ready()
	if site_inventory == null:
		return

	var balance_label := find_child("BalanceLabel", true, false) as Label
	if balance_label == null:
		push_error("DeniDemoStore requires a BalanceLabel node.")
		return
	_balance_label = balance_label
	if not PlayerStats.money_changed.is_connected(_update_balance):
		PlayerStats.money_changed.connect(_update_balance)
	_update_balance()

func _update_balance() -> void:
	_balance_label.text = "$%.2f" % PlayerStats.Money
