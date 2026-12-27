class_name WorkshopBench
extends HubStation
## The Carver's Workshop in Runewick (hub spec H13 to H16): salvage gear, learn recipes from
## the bag, and enchant gear, worn or in the bag, with known recipes.

var _rng := RandomNumberGenerator.new()
## Bag index of the gear piece picked for enchanting, or -1.
var _picked: int = -1
## Slot of the worn piece picked for enchanting instead, or "".
var _picked_worn: String = ""
var smith: NpcModel


func _ready() -> void:
	super._ready()
	title = "Enchanter's Workshop"
	_rng.randomize()
	# Workbench, an anvil and an enchanting bowl with a rune burning over it.
	Scenery.block(self, Vector3(3.0, 0.9, 1.2), Vector3(0, 0.45, 0))
	Scenery.block(self, Vector3(0.9, 0.8, 0.9), Vector3(2.4, 0.4, 0.2))
	var s := Sculpt.new(99)
	Props.table(s, Vector3.ZERO, 0, Vector3(3.0, 0.95, 1.2))
	s.cyl(0.36, 0.3, 0.45, Vector3(2.4, 0, 0.2), Props.DARK_WOOD, 8)
	s.box(Vector3(0.42, 0.28, 0.36), Vector3(2.4, 0.58, 0.2), Props.IRON, Vector3.ZERO, Vector2(1.5, 1.0))
	s.box(Vector3(0.95, 0.16, 0.42), Vector3(2.45, 0.79, 0.2), Props.IRON.lightened(0.12))
	s.lathe([Vector2(0.14, 0), Vector2(0.34, 0.14), Vector2(0.4, 0.26), Vector2(0.32, 0.26), Vector2(0.2, 0.14)], Vector3(0, 0.95, 0), Props.BRONZE, 10)
	s.layer = Sculpt.Layer.GLOW
	s.cyl(0.3, 0.3, 0.01, Vector3(0, 1.16, 0), Props.RUNE_BLUE.darkened(0.2), 10)
	VowMarks.mark(s, 5, Vector3(0, 1.3, 0), 0.55, Props.RUNE_BLUE, 0.1)
	s.layer = Sculpt.Layer.SOLID
	Props.urn(s, Vector3(-1.15, 0.95, -0.2), 0.42, Color(0.4, 0.45, 0.5))
	Props.urn(s, Vector3(-0.85, 0.95, 0.15), 0.32)
	Props.sword(s, Vector3(1.2, 0.98, 0.35), 1.1, Vector3(90, 60, 0))
	s.commit(self)
	smith = NpcModel.new().build("goban")
	add_child(smith)
	smith.position = Vector3(0.75, 0, -0.95)
	smith.rotation_degrees.y = 172
	Greybox.label(self, "ENCHANTER'S WORKSHOP\nSalvage · Learn · Enchant", Vector3(0, 3.0, 0), 36)


func interact(player: Player) -> void:
	super.interact(player)
	if is_open():
		smith.talk()


func current_prompt(_player: Player) -> String:
	return "Use the Enchanter's Workshop"


func refresh() -> void:
	if not is_open():
		return
	window.clear()
	var bag := Game.bag
	if _picked >= bag.items.size() or (_picked >= 0 and bag.items[_picked].get("kind") != "gear"):
		_picked = -1
	var piece := _piece()
	# Enchant book (H16)
	window.heading("Enchant book (%d known)" % Game.won_recipes.size())
	if Game.won_recipes.is_empty():
		window.row("[color=#9aa]No recipes yet. Buy one from Old Cathal or win one from a boss, then Learn it below.[/color]")
	for r: String in Game.won_recipes:
		var cost := Workshop.recipe_cost(data, r)
		var afford := Workshop.can_afford(bag, cost)
		var slot := Workshop.recipe_slot(data, r)
		var line := "[color=#7fe0ff]%s[/color] [color=#9aa](%s)[/color]\n   %s  [color=%s]Cost: %s[/color]" % [ShownNames.of(r), slot, Workshop.recipe_effect(data, r), "#ddd" if afford else "#866", Workshop.cost_text(cost)]
		var can := afford and String(piece.get("slot", "")) == slot
		window.row(line, "Enchant", _enchant.bind(r, false), can)
	window.heading("Worn gear")
	for slot in Game.progression.slots:
		var chosen := slot == _picked_worn
		window.row(("[color=#8f8]> [/color]" if chosen else "") + item_text(Game.equipment.item_in(slot)), "Picked" if chosen else "Pick", _pick_worn.bind(slot), not chosen)
	# Gear to salvage or pick (H13, H15)
	window.heading("Gear in your bag")
	var any := false
	for i in bag.items.size():
		var it := bag.items[i]
		if it.get("kind") != "gear":
			continue
		any = true
		var mark := "[color=#8f8]> [/color]" if i == _picked else ""
		var b := window.row(mark + item_text(it), "Pick" if i != _picked else "Picked", _pick.bind(i), i != _picked)
		var salvage := Button.new()
		salvage.text = "Salvage"
		salvage.custom_minimum_size = Vector2(90, 0)
		salvage.pressed.connect(_salvage.bind(i, false))
		b.get_parent().add_child(salvage)
	if not any:
		window.row("[color=#9aa]No gear in your bag. Bosses drop gear.[/color]")
	# Recipes to learn (H14)
	var learnable := false
	for i in bag.items.size():
		if bag.items[i].get("kind") == "recipe":
			if not learnable:
				window.heading("Recipes in your bag")
				learnable = true
			window.row(item_text(bag.items[i]), "Learn", _learn.bind(i))
	window.heading("Materials")
	var mats: Array[String] = []
	for it in bag.items:
		if it.get("kind") == "material":
			mats.append("%s x%d" % [ShownNames.of_item(it), int(it.get("count", 1))])
	window.row(", ".join(mats) if not mats.is_empty() else "[color=#9aa]None[/color]")
	if not piece.is_empty():
		window.status("Picked: %s. Enchants for its slot light up." % item_text(piece))
	else:
		window.status("[color=#9aa]Pick a gear piece, then press Enchant on a recipe for its slot.[/color]")


func _pick(i: int) -> void:
	_picked = i
	_picked_worn = ""
	refresh()


func _pick_worn(slot: String) -> void:
	_picked = -1
	_picked_worn = slot
	refresh()


## The piece picked for enchanting, or {}.
func _piece() -> Dictionary:
	if _picked_worn != "":
		return Game.equipment.item_in(_picked_worn)
	return Game.bag.items[_picked] if _picked >= 0 else {}


func _salvage(i: int, confirmed: bool) -> void:
	var r := Workshop.salvage(data, Game.bag, i, _rng, confirmed)
	if r.get("ok", false):
		_picked = -1
	_after(r)
	if r.get("confirm", false):
		window.row("[color=#fd6]Confirm: salvage it and lose its vows and enchant?[/color]", "Yes, salvage", _salvage.bind(i, true))


func _learn(i: int) -> void:
	var r := Workshop.learn(Game.bag, Game.won_recipes, i)
	if r.get("ok", false) and _picked > i:
		_picked -= 1
	_after(r)


func _enchant(recipe: String, confirmed: bool) -> void:
	var item := _piece()
	if item.is_empty():
		return
	var r := Workshop.enchant_item(data, Game.bag, Game.won_recipes, item, recipe, confirmed)
	# Spending materials can remove emptied stacks and shift bag slots: find the piece again.
	if _picked >= 0:
		_picked = Game.bag.items.find_custom(func(it: Dictionary) -> bool: return is_same(it, item))
	_after(r)
	if r.get("confirm", false):
		window.row("[color=#fd6]Confirm: replace the old enchant?[/color]", "Yes, replace", _enchant.bind(recipe, true))


func _after(r: Dictionary) -> void:
	if r.get("ok", false):
		Game.gear_changed_by_hand()
	refresh()
	window.show_result(r)
