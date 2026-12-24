class_name HubWeeklyBoard
extends HubStation
## The Weekly Board in Rune Square (hub spec H21). Shows this week's goals and the weekly cache
## from the weekly goals system at Game.weekly. Read through get() so the hub still runs in a
## build where that system hasn't landed yet.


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


func _weekly() -> Object:
	var w: Variant = Game.get("weekly")
	return w as Object


func refresh() -> void:
	if not is_open():
		return
	window.clear()
	var w := _weekly()
	if w == null or not w.has_method(&"goals"):
		window.heading("This week's goals")
		window.row("[color=#9aa]The weekly goals arrive soon. Clear dungeons and come back here when they do.[/color]")
		return
	var week := int(w.call(&"week_id")) if w.has_method(&"week_id") else 0
	window.heading("This week's goals (week %d)" % week)
	for g: Dictionary in w.call(&"goals"):
		var done := bool(g.get("done", false))
		var mark := "[color=#8f8]DONE[/color]" if done else "%d / %d" % [int(g.get("progress", 0)), int(g.get("target", 1))]
		window.row("%s   %s\n   [color=#fd6]Reward: %s[/color]" % [g.get("title", "?"), mark, g.get("reward", "")])
	if w.has_method(&"vault_options"):
		window.heading("Weekly cache: pick one")
		for o: Dictionary in w.call(&"vault_options"):
			var item: Dictionary = o.get("item", {})
			var unlocked := bool(o.get("unlocked", false))
			var text := item_text(item) if not item.is_empty() else "[color=#9aa]%s[/color]" % o.get("needs", "Locked")
			window.row(text, "Claim", _claim.bind(int(o.get("index", 0))), unlocked and not item.is_empty())


func _claim(index: int) -> void:
	var w := _weekly()
	if w == null or not w.has_method(&"claim_vault"):
		return
	var got: Dictionary = w.call(&"claim_vault", index)
	refresh()
	if got.is_empty():
		window.show_result({"ok": false, "message": "Nothing to claim there."})
	else:
		Game.save_progress()
		window.show_result({"ok": true, "message": "Claimed %s." % got.get("name", "your reward")})
