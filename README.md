# MFG Gamblers Jam

### Data Classes
- [item](script/items/item.gd)

### Active price modifiers
- Marketplace listings calculate their price through `MarketManager.get_price()`. The manager starts with the item's base value and quality, then calls `apply(item, current_price)` on every active modifier whose category matches the item (or is `Item.ItemCategory.ALL`).
- `Modifier.apply()` is the extension point for custom effects. Override it in a `Modifier` subclass to implement custom category pricing. The built-in implementation multiplies by a random value between `min_value_modifier` and `max_value_modifier`, selected once when the modifier becomes active so a listing's price remains stable for that active period.
- `Listing.current_price` uses the adjusted market price and then applies any deal discount. Explicit player asking prices are not changed by market modifiers.
- Add a configured modifier resource like this:

```gdscript
var gem_boom := Modifier.new()
gem_boom.modifier_category = Item.ItemCategory.RARE_GEMS
gem_boom.min_value_modifier = 2.5
gem_boom.max_value_modifier = 2.5
gem_boom.duaration = 30.0
MarketManager.add_modifier(&"gem_boom", gem_boom)
```

### Granting items to the player
- Any gameplay code can add one or more items directly to the player inventory with `PlayerInventory.grant_item(item, quantity, unit_purchase_price)`.
- `unit_purchase_price` defaults to `0.0`, making reward grants free. For example, an ad reward can call `PlayerInventory.grant_item(reward_item, 2)` to grant two items without charging the player.
- Granted items stack with matching inventory items that have the same purchase price. The existing `PlayerInventory.add_purchased_item(item, unit_purchase_price)` method remains available for one-item store purchases.
