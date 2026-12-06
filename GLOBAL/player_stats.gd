extends Node

signal money_changed

var Money: float = 2000.0:
	set(value):
		if Money == value:
			return
		Money = value
		money_changed.emit()

