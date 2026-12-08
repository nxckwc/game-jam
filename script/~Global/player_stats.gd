extends Node

signal money_changed
## Fired whenever something gives the player an item (ads, buyer/seller, ...).
## The future inventory connects to this. `source` says where it came from, e.g. &"ad".
signal item_rewarded(item: Item, quantity: int, source: StringName)

var Money: float = 2000.0:
	set(value):
		if Money == value:
			return
		Money = value
		money_changed.emit()

## Item rewards nobody has collected yet (there's no inventory yet).
## Each entry: {"item": Item, "quantity": int, "source": StringName}
var pending_item_rewards: Array[Dictionary] = []


## The one place every item reward goes through. Emits item_rewarded; if nothing is
## listening yet, the reward is kept in pending_item_rewards so it isn't lost.
func reward_item(item: Item, quantity: int = 1, source: StringName = &"") -> void:
	if item == null or quantity < 1:
		return
	if item_rewarded.get_connections().is_empty():
		pending_item_rewards.append({"item": item, "quantity": quantity, "source": source})
	item_rewarded.emit(item, quantity, source)


## For the future inventory: call once in _ready() to collect rewards earned before it existed,
## then connect to item_rewarded for new ones.
func take_pending_item_rewards() -> Array[Dictionary]:
	var rewards := pending_item_rewards
	pending_item_rewards = []
	return rewards
