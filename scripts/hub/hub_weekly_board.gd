class_name HubWeeklyBoard
extends HubStation
## The Weekly Board in Rune Square (hub spec H21). Shows this week's goals and the weekly cache
## from the weekly goals system at Game.weekly.


func _ready() -> void:
	super._ready()
	title = "Weekly Board"
	Scenery.block(self, Vector3(3.1, 3.0, 0.3), Vector3(0, 1.5, 0))
	var s := Sculpt.new(55)
	for x: float in [-1.45, 1.45]:
		s.box(Vector3(0.2, 3.1, 0.2), Vector3(x, 1.55, -0.12), Props.DARK_WOOD, Vector3.ZERO, Vector2(0.8, 0.8))
	for i in 5:
		s.box(Vector3(2.9, 0.38, 0.1), Vector3(0, 1.1 + i * 0.4, 0), s.vary(Props.WOOD, 0.12))
	Props.gable_roof(s, Vector3(0, 3.0, 0), Vector3(3.7, 0.5, 1.1), Props.DARK_WOOD.lightened(0.05), false)
	# Pinned notes, one with a wax seal.
	for i in 6:
		var at := Vector3(-0.9 + (i % 3) * 0.9 + s.rng.randf_range(-0.08, 0.08), 2.4 - (i / 3) * 0.8, 0.07)
		s.box(Vector3(0.58, 0.62, 0.015), at, Color(0.88, 0.8, 0.62), Vector3(0, 0, s.rng.randf_range(-7, 7)))
		for l in 4:
			s.box(Vector3(0.4 - (l % 2) * 0.1, 0.025, 0.01), at + Vector3(-0.02, 0.18 - l * 0.09, 0.012), Color(0.35, 0.27, 0.2))
		s.ball(Vector3.ONE * 0.04, at + Vector3(0, 0.26, 0.02), Color(0.65, 0.15, 0.12) if i % 2 == 0 else Props.IRON, 0.0, 0)
	s.commit(self)
	Greybox.label(self, "WEEKLY BOARD", Vector3(0, 3.5, 0), 40)


func current_prompt(_player: Player) -> String:
	return "Read the Weekly Board"


func refresh() -> void:
	if not is_open():
		return
	window.clear()
	window.heading("This week's goals (week %d)" % Game.weekly.week_id())
	for g in Game.weekly.goals():
		var mark := "[color=#8f8]DONE[/color]" if g["done"] else "%d / %d" % [g["progress"], g["target"]]
		window.row("%s   %s\n   [color=#fd6]Reward: %s[/color]" % [g["title"], mark, g["reward"]])
	var options := Game.weekly.vault_options()
	window.heading("Weekly cache" + (": pick one" if not options.is_empty() else ""))
	if options.is_empty():
		window.row("[color=#9aa]%s[/color]" % ("You opened this week's cache. " if Game.weekly.cache.get("claimed", false) else "Nothing in it yet. ")
			+ "[color=#9aa]Clear Saltgrave this week (%d so far) and next week you can pick a piece of gear here.[/color]" % Game.weekly.clears_this_week())
	for o in options:
		var item: Dictionary = o["item"]
		var text := item_text(item) if o["unlocked"] else "[color=#9aa]%s[/color]" % o["needs"]
		window.row(text, "Claim", _claim.bind(o["index"]), o["unlocked"])


func _claim(index: int) -> void:
	var got := Game.weekly.claim_vault(index)
	refresh()
	if got.is_empty():
		window.show_result({"ok": false, "message": "Your bag is full. Sell or salvage something first."})
	else:
		Game.save_progress()
		window.show_result({"ok": true, "message": "Claimed %s." % ShownNames.of_item(got)})
