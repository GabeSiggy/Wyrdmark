class_name WorkshopBench
extends HubStation
## The Carver's Workshop in Runewick (hub spec H13 to H16): salvage gear, learn recipes from
## the bag, and enchant gear in the bag with known recipes.

var _rng := RandomNumberGenerator.new()
## Bag index of the gear piece picked for enchanting, or -1.
var _picked: int = -1


func _ready() -> void:
	super._ready()
	title = "Carver's Workshop"
	_rng.randomize()
	# Workbench, an anvil-stone and a glowing carving rune.
	Greybox.box(self, Vector3(3.0, 0.9, 1.2), Vector3(0, 0.45, 0), Color(0.38, 0.27, 0.16))
	Greybox.box(self, Vector3(0.9, 0.8, 0.9), Vector3(2.4, 0.4, 0.2), Color(0.35, 0.36, 0.4))
	var rune := BoxMesh.new()
	rune.size = Vector3(0.12, 0.6, 0.05)
	Greybox.prop(self, rune, Vector3(0, 1.4, 0), Color(0.4, 0.9, 1.0), 3.0)
	Greybox.label(self, "CARVER'S WORKSHOP\nSalvage · Learn · Enchant", Vector3(0, 3.0, 0), 36)


func current_prompt(_player: Player) -> String:
	return "Use the Carver's Workshop"


func refresh() -> void:
	if not is_open():
		return
	window.clear()
	var bag := Game.bag
	if _picked >= bag.items.size() or (_picked >= 0 and bag.items[_picked].get("kind") != "gear"):
		_picked = -1
	# Enchant book (H16)
	window.heading("Enchant book (%d known)" % Game.won_recipes.size())
	if Game.won_recipes.is_empty():
		window.row("[color=#9aa]No recipes yet. Buy one from Old Cathal or win one from a boss, then Learn it below.[/color]")
	for r: String in Game.won_recipes:
		var cost := Workshop.recipe_cost(data, r)
		var afford := Workshop.can_afford(bag, cost)
		var slot := Workshop.recipe_slot(data, r)
		var line := "[color=#7fe0ff]%s[/color] [color=#9aa](%s)[/color]\n   %s  [color=%s]Cost: %s[/color]" % [r, slot, Workshop.recipe_effect(data, r), "#ddd" if afford else "#866", Workshop.cost_text(cost)]
		var can := afford and _picked >= 0 and String(bag.items[_picked].get("slot", "")) == slot
		window.row(line, "Enchant", _enchant.bind(r, false), can)
	# Gear to salvage or pick (H13, H15)
	window.heading("Your gear")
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
			mats.append("%s x%d" % [it.get("name"), int(it.get("count", 1))])
	window.row(", ".join(mats) if not mats.is_empty() else "[color=#9aa]None[/color]")
	if _picked >= 0:
		window.status("Picked: %s. Enchants for its slot light up." % item_text(bag.items[_picked]))
	else:
		window.status("[color=#9aa]Pick a gear piece, then press Enchant on a recipe for its slot.[/color]")


func _pick(i: int) -> void:
	_picked = i
	refresh()


func _salvage(i: int, confirmed: bool) -> void:
	var r := Workshop.salvage(data, Game.bag, i, _rng, confirmed)
	if r.get("ok", false):
		_picked = -1
	_after(r)
	if r.get("confirm", false):
		window.row("[color=#fd6]Confirm: salvage it and lose its runes and enchant?[/color]", "Yes, salvage", _salvage.bind(i, true))


func _learn(i: int) -> void:
	var r := Workshop.learn(Game.bag, Game.won_recipes, i)
	if r.get("ok", false) and _picked > i:
		_picked -= 1
	_after(r)


func _enchant(recipe: String, confirmed: bool) -> void:
	var item := Game.bag.items[_picked] if _picked >= 0 else {}
	var r := Workshop.enchant(data, Game.bag, Game.won_recipes, _picked, recipe, confirmed)
	# Spending materials can remove emptied stacks and shift bag slots: find the piece again.
	_picked = Game.bag.items.find(item) if not item.is_empty() else -1
	_after(r)
	if r.get("confirm", false):
		window.row("[color=#fd6]Confirm: replace the old enchant?[/color]", "Yes, replace", _enchant.bind(recipe, true))


func _after(r: Dictionary) -> void:
	if r.get("ok", false):
		Game.save_progress()
	refresh()
	window.show_result(r)
