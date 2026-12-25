class_name HubWeeklyBoard
extends HubStation
## The Weekly Board in Rune Square (hub spec H21). Shows this week's goals and the weekly cache
## from the weekly goals system at Game.weekly.


func _ready() -> void:
	super._ready()
	title = "Weekly Board"
	Greybox.box(self, Vector3(3.0, 2.2, 0.2), Vector3(0, 1.9, 0), Color(0.4, 0.3, 0.18))
	for x in [-1.4, 1.4]:
		Greybox.pillar(self, 0.1, 3.0, Vector3(x, 0, -0.15), Color(0.3, 0.22, 0.13))
	# Pinned notes.
	for i in 6:
		var note := BoxMesh.new()
		note.size = Vector3(0.6, 0.5, 0.02)
		Greybox.prop(self, note, Vector3(-0.9 + (i % 3) * 0.9, 2.4 - (i / 3) * 0.8, 0.12), Color(0.9, 0.85, 0.7))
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
	window.heading("Weekly cache: pick one")
	for o in Game.weekly.vault_options():
		var item: Dictionary = o["item"]
		var text := item_text(item) if o["unlocked"] else "[color=#9aa]%s[/color]" % o["needs"]
		window.row(text, "Claim", _claim.bind(o["index"]), o["unlocked"])


func _claim(index: int) -> void:
	var got := Game.weekly.claim_vault(index)
	refresh()
	if got.is_empty():
		window.show_result({"ok": false, "message": "Nothing to claim there."})
	else:
		Game.save_progress()
		window.show_result({"ok": true, "message": "Claimed %s." % got["name"]})
