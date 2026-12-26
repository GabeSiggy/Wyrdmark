class_name WeeklyPanel
extends CanvasLayer
## The Weekly Board's window (WG9): time to reset, weekly goals, Wyrd Cache, gear track and Wyrd luck.
## Reusable: the hub town can make one and call open() and close().

var _panel: PanelContainer
var _text: RichTextLabel


func _ready() -> void:
	layer = 50
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.1, 0.92)
	sb.border_color = Color(0.7, 0.55, 1.0, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.custom_minimum_size = Vector2(620, 0)
	_text.meta_clicked.connect(_on_clicked)
	_panel.add_child(_text)
	visible = false
	Game.weekly_changed.connect(func() -> void:
		if visible:
			refresh())


func _process(_delta: float) -> void:
	if not visible:
		return
	var vp := get_viewport().get_visible_rect().size
	_panel.position = Vector2((vp.x - _panel.size.x) * 0.5, maxf(20.0, (vp.y - _panel.size.y) * 0.4))
	# The countdown ticks; a reset while open also shows up here.
	if Engine.get_process_frames() % 30 == 0:
		if Game.weekly.refresh():
			Game.save_progress()
		refresh()


func is_open() -> bool:
	return visible


func open() -> void:
	if Game.weekly.refresh():
		Game.save_progress()
	visible = true
	refresh()


func close() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"clear_target"):
		close()
		get_viewport().set_input_as_handled()


func _on_clicked(meta: Variant) -> void:
	var s := str(meta)
	if s.begins_with("claim:"):
		var item := Game.weekly.claim_vault(int(s.trim_prefix("claim:")))
		if item.is_empty():
			Game.announce("Your bag is full. Make room, then open the cache.", Color(1.0, 0.5, 0.4))
		else:
			Game.announce("Wyrd Cache: %s is in your bag (B to wear it)" % ShownNames.of_item(item), Color(0.75, 0.6, 1.0))
			Game.save_progress()
			Game.weekly_changed.emit()
	refresh()


func refresh() -> void:
	_text.text = board_text()


## The board as BBCode. Static so tests and other scenes can read it.
static func board_text() -> String:
	var w := Game.weekly
	var t := Game.progression
	var lines: Array[String] = []
	var left := w.seconds_until_reset()
	lines.append("[center][b][font_size=24]Weekly Board[/font_size][/b]\n[color=#bbb]New week in %dd %dh %dm  (Tuesday 00:00 UTC)[/color][/center]" % [left / 86400, (left % 86400) / 3600, (left % 3600) / 60])
	# Goals
	lines.append("\n[b][color=#c9a6ff]This week's goals[/color][/b]")
	for g in w.goals():
		var mark := "[color=#6f6]✔[/color]" if g["done"] else "[color=#888]○[/color]"
		lines.append("%s %s  [b]%d / %d[/b]\n      [color=#9aa]Reward: %s[/color]" % [mark, g["title"], g["progress"], g["target"], g["reward"]])
	# Cache progress this week
	var clears := w.clears_this_week()
	var unlocked := w.unlocked_choices(clears)
	var steps: Array[String] = []
	for i in t.cache_thresholds.size():
		var need := t.cache_thresholds[i]
		steps.append(("[color=#6f6]%d clears ✔[/color]" if clears >= need else "[color=#888]%d clears[/color]") % need)
	lines.append("\n[b][color=#c9a6ff]Wyrd Cache[/color][/b]  Clears this week: [b]%d[/b]   %s" % [clears, "   ".join(steps)])
	lines.append("[color=#9aa]Each step unlocks one more choice in next week's cache. A Mark clear makes a choice item level %d instead of %d.[/color]" % [t.cache_item_level_by_tier[mini(1, t.cache_item_level_by_tier.size() - 1)], t.cache_item_level_by_tier[0]])
	if unlocked > 0:
		lines.append("[color=#c9a6ff]Next week: %d choice%s waiting.[/color]" % [unlocked, "" if unlocked == 1 else "s"])
	# Cache to open now
	if w.cache_ready():
		lines.append("\n[b][color=#ffd36b]Your cache from last week is ready. Pick ONE:[/color][/b]")
		for o in w.vault_options():
			if o["unlocked"]:
				var it: Dictionary = o["item"]
				var tag := "  [color=#c9a6ff](Wyrd's pick: your weakest slot)[/color]" if it.get("wyrd_pick", false) else ""
				lines.append("  [url=claim:%d][b]Choose[/b][/url]  %s%s%s" % [o["index"], LootRoller.describe(it), Game.upgrade_tag(it), tag])
			else:
				lines.append("  [color=#666]Locked (needed %s)[/color]" % o["needs"])
	elif not w.cache.is_empty() and w.cache.get("claimed", false):
		lines.append("[color=#9aa]You opened last week's cache. Clear the dungeon this week to fill the next one.[/color]")
	# Gear track
	var eq := Game.equipment
	var score := eq.gear_score()
	lines.append("\n[b][color=#c9a6ff]Gear track[/color][/b]  Gear score [b]%.1f[/b]  (%d%% power)" % [score, int(eq.power() * 100)])
	var track: Array[String] = []
	var next_i := -1
	for i in t.track_scores.size():
		var reached := score >= t.track_scores[i]
		if not reached and next_i < 0:
			next_i = i
		track.append(("[color=#6f6]%s %d[/color]" if reached else "[color=#888]%s %d[/color]") % [t.track_names[i].split(" (")[0], int(t.track_scores[i])])
	lines.append("  " + "  >  ".join(track))
	var low := eq.lowest_slot()
	lines.append("[color=#9aa]Next: %s. %s is your weakest slot (item level %d): Wyrd's pick in the cache targets it.[/color]" % [
		("reach %d (%s)" % [int(t.track_scores[next_i]), t.track_names[next_i]]) if next_i >= 0 else "you are at the top", low, eq.item_level_in(low)])
	# Wyrd
	var loot: LootTable = w.loot_table
	var clear_pts := Game.total_clears() * (loot.clear_bonus_per_clear * 100.0 if loot != null else 0.05)
	lines.append("\n[b][color=#c9a6ff]Wyrd[/color][/b]  Super rare recipe luck: [b]+%.2f%%[/b] from %d clears, [b]+%.2f%%[/b] from weekly goals. Only for recipes you have not won." % [clear_pts, Game.total_clears(), w.wyrd_points])
	lines.append("\n[color=#777]E or Esc closes. F8 (testing) skips to next week.[/color]")
	return "\n".join(lines)
