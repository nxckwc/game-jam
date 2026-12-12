class_name AdData
extends Resource
## One ad's content AND what clicking it does. Create these from the AdManager inspector
## (Ad Pool -> Add Element), or save one as a .tres file to reuse it.
##
## To add a new kind of ad: add a value to Outcome, then handle it in
## get_debug_text() and apply_outcome() below (plus any new fields it needs).

enum Outcome { BAIT, MONEY_REWARD, ITEM_REWARD, SCAM }

@export var title := "NEW AD"
@export var headline := "HEADLINE"
@export_multiline var blurb := ""
@export var cta := "CLICK"
@export_group("Colors")
@export var bg := Color(1.0, 0.92, 0.25)
@export var accent := Color(0.85, 0.05, 0.05)

@export_group("Outcome")
## What clicking the ad body does. Fill in the matching subgroup below; the others are ignored.
@export var outcome: Outcome = Outcome.BAIT
## Relative chance this ad is picked when spawning. Lower it to make good ads rare.
@export_range(0.0, 100.0, 0.1, "or_greater") var spawn_weight: float = 1.0

@export_subgroup("Bait")
## How many extra ads pop up next to this one.
@export_range(0, 10, 1, "or_greater") var bait_spawn_count: int = 2

@export_subgroup("Money Reward")
## Dollar range, rolled when the ad spawns.
@export var money_min: int = 50
@export var money_max: int = 300

@export_subgroup("Item Reward")
## One of these is picked when the ad spawns.
@export var reward_items: Array[Item] = []
@export_range(1, 99, 1) var item_min_quantity: int = 1
@export_range(1, 99, 1) var item_max_quantity: int = 1

@export_subgroup("Scam")
## Dollar range taken, rolled when the ad spawns.
@export var scam_min: int = 50
@export var scam_max: int = 250
## If above 0, take this fraction of the player's CURRENT money instead of the range.
@export_range(0.0, 1.0, 0.01) var scam_percent: float = 0.0
@export_subgroup("")

@export_group("Image Ad")
@export var body_texture: Texture2D

## AdPopup receives a Dictionary. "outcome" holds this ad's rolled values (amount, item...).
func to_dict() -> Dictionary:
	return {
		"title": title,
		"headline": headline,
		"blurb": blurb,
		"cta": cta,
		"bg": bg,
		"accent": accent,
		"body_texture": body_texture,
		"outcome": roll_outcome(),
	}


## Rolls the random parts once per spawned ad, so the debug text matches what you get.
func roll_outcome() -> Dictionary:
	var rolled := {
		"type": outcome,
		"close_on_click": outcome != Outcome.BAIT,
		"spawn_count": bait_spawn_count,
		"amount": _roll_amount(),
		"percent": scam_percent,
		"item": null,
		"quantity": randi_range(mini(item_min_quantity, item_max_quantity), maxi(item_min_quantity, item_max_quantity)),
	}
	var items := reward_items.filter(func(i): return i != null)
	if not items.is_empty():
		rolled.item = items.pick_random()
	return rolled


func _roll_amount() -> int:
	var lo := scam_min if outcome == Outcome.SCAM else money_min
	var hi := scam_max if outcome == Outcome.SCAM else money_max
	return randi_range(mini(lo, hi), maxi(lo, hi))


## Headline shown while AdManager.show_debug_labels is on. "" = keep the normal headline.
static func get_debug_text(rolled: Dictionary) -> String:
	match rolled.get("type", Outcome.BAIT):
		Outcome.MONEY_REWARD:
			return "DEBUG: REWARD $%d" % rolled.amount
		Outcome.ITEM_REWARD:
			if rolled.item == null:
				return "DEBUG: REWARD (no item set)"
			return "DEBUG: REWARD %s x%d" % [rolled.item.item_name, rolled.quantity]
		Outcome.SCAM:
			if rolled.percent > 0.0:
				return "DEBUG: SCAM -%d%%" % roundi(rolled.percent * 100.0)
			return "DEBUG: SCAM -$%d" % rolled.amount
	return ""


## Runs the outcome. Returns a summary for whoever listens (always has a "type" key).
## `manager` is the AdManager (typed as Node on purpose: naming AdManager here causes a circular load).
static func apply_outcome(rolled: Dictionary, ad: Control, manager: Node) -> Dictionary:
	match rolled.get("type", Outcome.BAIT):
		Outcome.BAIT:
			if manager != null and manager.has_method(&"spawn_ads_near"):
				manager.call(&"spawn_ads_near", ad, rolled.spawn_count)
			return {"type": Outcome.BAIT, "spawned": rolled.spawn_count}
		Outcome.MONEY_REWARD:
			PlayerStats.Money += rolled.amount
			return {"type": Outcome.MONEY_REWARD, "amount": rolled.amount}
		Outcome.ITEM_REWARD:
			var granted := false
			if rolled.item != null:
				granted = PlayerInventory.grant_item(
					rolled.item,
					rolled.quantity
				)
			return {
				"type": Outcome.ITEM_REWARD,
				"item": rolled.item,
				"quantity": rolled.quantity if granted else 0,
			}
		Outcome.SCAM:
			var take: float = PlayerStats.Money * rolled.percent if rolled.percent > 0.0 else float(rolled.amount)
			take = minf(take, PlayerStats.Money)
			PlayerStats.Money -= take
			return {"type": Outcome.SCAM, "amount": take}
	return {"type": rolled.get("type")}
