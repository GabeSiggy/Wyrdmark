class_name Shop
extends RefCounted
## Buying and selling at a hub vendor (hub spec H9 to H12). Pure logic: works on a Bag and a
## gold amount, so it can be unit tested. Every call returns
## {"ok": bool, "gold": new gold, "message": String}.


## Buys one stock entry ({"name", "kind", "count", "price"}). H10.
static func buy(bag: Bag, gold: int, entry: Dictionary) -> Dictionary:
	var price := int(entry.get("price", 0))
	var item_name := String(entry.get("name", "?"))
	if gold < price:
		return {"ok": false, "gold": gold, "message": "Not enough gold for %s (costs %d, you have %d)." % [ShownNames.of(item_name), price, gold]}
	var item := {"kind": String(entry.get("kind", "material")), "name": item_name}
	if item["kind"] == "material":
		item["count"] = int(entry.get("count", 1))
	if not bag.add(item):
		return {"ok": false, "gold": gold, "message": "Your bag is full."}
	var label := ShownNames.of(item_name)
	if int(entry.get("count", 1)) > 1:
		label += " x%d" % int(entry.get("count", 1))
	return {"ok": true, "gold": gold - price, "message": "Bought %s for %d gold." % [label, price]}


## Gold a vendor pays for this bag item, or 0 if they won't buy it (materials).
static func sell_price(data: HubData, item: Dictionary) -> int:
	match String(item.get("kind", "")):
		"gear":
			return int(data.sell_price_by_rarity.get(String(item.get("rarity", "")), 0))
		"recipe":
			return data.recipe_sell_price
	return 0


## True when selling (or salvaging) this item would also destroy runes or an enchant (R5.2).
static func needs_confirm(item: Dictionary) -> bool:
	return String(item.get("enchant", "")) != "" or RuneFusion.has_runes(item)


## Sells the bag item at index. Pass confirmed = true after the player confirms a piece with
## runes or an enchant. H9.
static func sell(data: HubData, bag: Bag, gold: int, index: int, confirmed: bool = false) -> Dictionary:
	if index < 0 or index >= bag.items.size():
		return {"ok": false, "gold": gold, "message": "Nothing there to sell."}
	var item := bag.items[index]
	var price := sell_price(data, item)
	if price <= 0:
		return {"ok": false, "gold": gold, "message": "Vendors don't buy %s." % ShownNames.of(item.get("name", "that"))}
	if needs_confirm(item) and not confirmed:
		return {"ok": false, "gold": gold, "confirm": true, "message": "%s has vows or an enchant. They will be lost. Sell anyway?" % ShownNames.of_item(item)}
	bag.remove_at(index)
	return {"ok": true, "gold": gold + price, "message": "Sold %s for %d gold." % [ShownNames.of_item(item), price]}
