class_name VendorStall
extends HubStation
## A market stall in Runewick (hub spec H9 to H12): buy from the vendor's stock, sell gear and
## recipes from your bag for gold.

## Key into HubData.vendors ("materials" or "recipes").
@export var vendor_id: String = "materials"
@export var awning_color: Color = Color(0.6, 0.25, 0.2)


func _ready() -> void:
	super._ready()
	var v: Dictionary = data.vendors.get(vendor_id, {})
	title = String(v.get("title", "Vendor"))
	# Stall: counter, two posts and a cloth awning.
	Greybox.box(self, Vector3(3.2, 1.0, 1.0), Vector3(0, 0.5, 0), Color(0.42, 0.3, 0.18))
	for x in [-1.5, 1.5]:
		Greybox.pillar(self, 0.1, 2.6, Vector3(x, 0, -0.4), Color(0.35, 0.25, 0.15))
	var awning := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(3.6, 0.08, 1.8)
	awning.mesh = m
	awning.position = Vector3(0, 2.65, 0.1)
	awning.rotation_degrees.x = 12
	awning.material_override = Greybox.material(awning_color)
	add_child(awning)
	# The vendor, a simple figure behind the counter.
	Greybox.pillar(self, 0.35, 1.7, Vector3(0, 0, -0.9), Color(0.5, 0.42, 0.32))
	Greybox.prop(self, SphereMesh.new(), Vector3(0, 1.95, -0.9), Color(0.85, 0.7, 0.55))
	Greybox.label(self, title, Vector3(0, 3.3, 0), 36)


func current_prompt(_player: Player) -> String:
	return "Trade with " + title


func refresh() -> void:
	if not is_open():
		return
	window.clear()
	window.heading("For sale   (you have %d gold)" % Game.gold)
	var v: Dictionary = data.vendors.get(vendor_id, {})
	for entry: Dictionary in v.get("items", []):
		var label := String(entry["name"])
		if int(entry.get("count", 1)) > 1:
			label += " x%d" % int(entry["count"])
		if entry.get("kind") == "recipe":
			var r := String(entry["name"]).trim_prefix("Recipe: ")
			label = "[color=#ff9a2e]%s[/color]  [color=#9aa]%s[/color]" % [label, Workshop.recipe_effect(data, r)]
			if r in Game.won_recipes:
				label += " [color=#8f8](known)[/color]"
		window.row("%s   [color=#fd6]%d gold[/color]" % [label, int(entry["price"])], "Buy", _buy.bind(entry), Game.gold >= int(entry["price"]))
	window.heading("Sell from your bag")
	var any := false
	for i in Game.bag.items.size():
		var it := Game.bag.items[i]
		var price := Shop.sell_price(data, it)
		if price <= 0:
			continue
		any = true
		window.row("%s   [color=#fd6]%d gold[/color]" % [item_text(it), price], "Sell", _sell.bind(i, false))
	if not any:
		window.row("[color=#9aa]Nothing to sell. Vendors buy gear and recipes, not materials.[/color]")


func _buy(entry: Dictionary) -> void:
	var r := Shop.buy(Game.bag, Game.gold, entry)
	Game.gold = int(r["gold"])
	_after(r)


func _sell(index: int, confirmed: bool) -> void:
	var r := Shop.sell(data, Game.bag, Game.gold, index, confirmed)
	Game.gold = int(r["gold"])
	_after(r)
	if r.get("confirm", false):
		window.row("[color=#fd6]Confirm: sell it and lose its runes and enchant?[/color]", "Yes, sell", _sell.bind(index, true))


func _after(r: Dictionary) -> void:
	if r.get("ok", false):
		Game.save_progress()
	refresh()
	window.show_result(r)
