class_name VendorStall
extends HubStation
## A market stall in Runewick (hub spec H9 to H12): buy from the vendor's stock, sell gear and
## recipes from your bag for gold.

## Key into HubData.vendors ("materials" or "recipes").
@export var vendor_id: String = "materials"
@export var awning_color: Color = Color(0.6, 0.25, 0.2)
var trader: NpcModel


func _ready() -> void:
	super._ready()
	var v: Dictionary = data.vendors.get(vendor_id, {})
	title = String(v.get("title", "Vendor"))
	# Stall: counter, posts, a striped awning that moves in the wind, and wares.
	Scenery.block(self, Vector3(3.2, 1.0, 1.0), Vector3(0, 0.5, 0))
	Scenery.block(self, Vector3(0.7, 1.8, 0.7), Vector3(0, 0.9, -0.9))
	var s := Sculpt.new(hash(vendor_id) % 1000)
	for i in 8:
		s.box(Vector3(0.38, 0.92, 0.1), Vector3(-1.4 + i * 0.4, 0.46, 0.45), s.vary(Props.WOOD, 0.14))
	for x: float in [-1.55, 1.55]:
		s.box(Vector3(0.1, 0.92, 0.95), Vector3(x, 0.46, 0), Props.WOOD)
		s.cyl(0.09, 0.08, 2.95, Vector3(x, 0, 0.75), Props.DARK_WOOD, 6)
		s.cyl(0.09, 0.08, 3.4, Vector3(x, 0, -1.25), Props.DARK_WOOD, 6)
	s.box(Vector3(3.4, 0.1, 1.15), Vector3(0, 0.97, 0.02), Props.PALE_WOOD)
	s.box(Vector3(3.3, 0.08, 0.08), Vector3(0, 2.92, 0.75), Props.DARK_WOOD)
	s.layer = Sculpt.Layer.SWAY
	var cream := Color(0.86, 0.8, 0.66)
	for i in 8:
		var c := awning_color if i % 2 == 0 else cream
		var x0 := -1.85 + i * 0.4625
		var x1 := x0 + 0.4625
		var back := 3.45
		var mid := 3.06
		s.sway(0.0)
		s.quad(Vector3(x0, mid, 0.0), Vector3(x1, mid, 0.0), Vector3(x1, back, -1.35), Vector3(x0, back, -1.35), c)
		s.quad(Vector3(x0, 2.96, 0.95), Vector3(x1, 2.96, 0.95), Vector3(x1, mid, 0.0), Vector3(x0, mid, 0.0), c)
		s.sway(0.35, 2.96, -0.4)
		s.tri(Vector3(x0, 2.96, 0.95), Vector3((x0 + x1) * 0.5, 2.62, 0.97), Vector3(x1, 2.96, 0.95), c)
	s.sway(0.0)
	s.layer = Sculpt.Layer.SOLID
	if vendor_id == "recipes":
		# Scrolls, books and rune tablets.
		for i in 5:
			s.cyl(0.06, 0.06, 0.42, Vector3(-1.2 + i * 0.16, 1.08 + (i % 2) * 0.08, -0.15), cream, 6, Vector3(90, 8 * i, 0))
		for i in 3:
			s.box(Vector3(0.42, 0.1, 0.3), Vector3(0.95, 1.07 + i * 0.1, 0.05), [Color(0.5, 0.2, 0.18), Color(0.22, 0.35, 0.45), Color(0.4, 0.36, 0.2)][i], Vector3(0, i * 13.0, 0))
		s.box(Vector3(0.42, 0.55, 0.08), Vector3(0.1, 1.28, 0.18), Props.STONE, Vector3(-14, 0, 0), Vector2(0.8, 1.0))
		s.layer = Sculpt.Layer.GLOW
		s.begin(Vector3(0.1, 1.1, 0.29), 0.0, 1.0, Vector2(-14, 0))
		RuneShapes.rune(s, 4, Vector3.ZERO, 0.34, Color(1.0, 0.65, 0.3), 0.14)
		s.end()
		s.layer = Sculpt.Layer.SOLID
	else:
		# Ingots, bowls of ore and glowing dust.
		for i in 5:
			s.box(Vector3(0.36, 0.1, 0.16), Vector3(-1.1 + (i % 3) * 0.2, 1.07 + (i / 3) * 0.1, 0.1), Props.BRONZE.lightened(0.1) if i % 2 == 0 else Props.IRON.lightened(0.25), Vector3(0, 80, 0), Vector2(0.85, 0.7))
		for i in 3:
			var at := Vector3(-0.1 + i * 0.5, 1.02, 0.12)
			s.lathe([Vector2(0.1, 0), Vector2(0.2, 0.12), Vector2(0.17, 0.12)], at, Props.WOOD, 8)
			s.layer = Sculpt.Layer.GLOW
			s.lathe([Vector2(0.17, 0), Vector2(0.0, 0.12)], at + Vector3(0, 0.1, 0), [Color(0.4, 0.8, 1.0), Color(0.75, 0.45, 0.95), Color(0.95, 0.75, 0.35)][i], 7)
			s.layer = Sculpt.Layer.SOLID
	s.commit(self)
	trader = NpcModel.new().build("cathal" if vendor_id == "recipes" else "muirne")
	add_child(trader)
	trader.position = Vector3(0, 0, -0.85)
	trader.rotation_degrees.y = 180
	Greybox.label(self, title, Vector3(0, 3.9, 0), 36)


func interact(player: Player) -> void:
	super.interact(player)
	if is_open():
		trader.talk()


func current_prompt(_player: Player) -> String:
	return "Trade with " + title


func refresh() -> void:
	if not is_open():
		return
	window.clear()
	window.heading("For sale   (you have %d gold)" % Game.gold)
	var v: Dictionary = data.vendors.get(vendor_id, {})
	for entry: Dictionary in v.get("items", []):
		var label := ShownNames.of_item(entry)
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
		window.row("[color=#fd6]Confirm: sell it and lose its vows and enchant?[/color]", "Yes, sell", _sell.bind(index, true))


func _after(r: Dictionary) -> void:
	if r.get("ok", false):
		Game.save_progress()
	refresh()
	window.show_result(r)
