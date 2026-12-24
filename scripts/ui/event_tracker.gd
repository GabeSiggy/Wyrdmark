class_name EventTracker
extends CanvasLayer
## The open-zone banner (zone spec Z9): the weather, and the nearest running dynamic event with
## its objective, timer, progress and your contribution tier so far. Its own layer, so the HUD
## is untouched.

var director: ZoneDirector
var _weather: Label
var _panel: PanelContainer
var _title: Label
var _objective: Label
var _bar: ProgressBar
var _status: Label


func _ready() -> void:
	layer = 11
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.position = Vector2(-336, 320)
	box.custom_minimum_size = Vector2(320, 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	_weather = _label(box, 18, Color(0.75, 0.85, 1.0))
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.05, 0.8)
	style.border_color = Color(1.0, 0.75, 0.3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	_panel.add_theme_stylebox_override(&"panel", style)
	box.add_child(_panel)
	var inner := VBoxContainer.new()
	_panel.add_child(inner)
	_title = _label(inner, 22, Color(1.0, 0.8, 0.35))
	_objective = _label(inner, 16, Color(0.95, 0.92, 0.85))
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 16)
	_bar.max_value = 1.0
	_bar.show_percentage = false
	inner.add_child(_bar)
	_status = _label(inner, 16, Color(0.9, 0.9, 0.9))
	_panel.visible = false


func _label(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.add_theme_color_override(&"font_outline_color", Color.BLACK)
	l.add_theme_constant_override(&"outline_size", 4)
	parent.add_child(l)
	return l


func _process(_delta: float) -> void:
	if director == null or director.zone == null:
		return
	var w := director.weather
	if w.is_squall():
		_weather.text = "Squall! %ds left. Cairns keep you dry." % int(ceil(w.time_left))
	else:
		_weather.text = "Clear skies. Squall in %ds." % int(ceil(w.time_left))
	var me := get_tree().get_first_node_in_group(&"player") as Player
	var site := _nearest_running(me)
	_panel.visible = site != null
	if site == null:
		return
	var lg := site.logic
	var d := lg.data
	_title.text = d.title
	_objective.text = d.objective
	var lines: Array[String] = []
	match d.kind:
		&"defend":
			var hp := lg.structure_health / maxf(d.structure_health, 1.0)
			_bar.value = hp
			lines.append("%s: %d%%   Wave %d of %d" % [site.structure.display_name if site.structure else "Structure", int(hp * 100), lg.waves_spawned, d.waves])
		&"capture":
			_bar.value = lg.progress()
			lines.append("Waystones carved: %d of %d" % [lg.rings_done(), lg.carve.size()])
		&"champion":
			var c := site.champion
			var hp := c.health / maxf(c.max_health, 1.0) if c != null and is_instance_valid(c) else 0.0
			_bar.value = hp
			lines.append("%s: %d%%   Enemies left: %d" % [c.display_name if c != null and is_instance_valid(c) else "Champion", int(hp * 100), lg.alive_enemies])
		_:
			_bar.value = 1.0 - (lg.time_left / d.time_limit if d.time_limit > 0.0 else 0.0)
			lines.append("Enemies left: %d" % lg.alive_enemies)
	if d.time_limit > 0.0:
		lines.append("Time left: %d:%02d" % [int(lg.time_left) / 60, int(lg.time_left) % 60])
	if me != null:
		var id := ZoneDirector.member_id(me)
		if lg.scores.has(id):
			var tier := ZoneRules.tier_for(float(lg.scores[id]), maxf(lg.top_score(), d.full_score), director.zone.gold_fraction, director.zone.silver_fraction, true)
			lines.append("Your contribution: %s" % ZoneRules.TIER_NAMES[tier])
		else:
			lines.append("Step closer to join in.")
	_status.text = "\n".join(lines)


## The closest running event whose area you're in or near (radius + 15m).
func _nearest_running(me: Player) -> EventSite:
	if me == null:
		return null
	var best: EventSite = null
	var best_d := INF
	for s: EventSite in director.sites.values():
		if not s.is_busy():
			continue
		var dist := EventSite._flat(me.global_position, s.global_position)
		if dist <= s.logic.data.radius + 15.0 and dist < best_d:
			best = s
			best_d = dist
	return best
