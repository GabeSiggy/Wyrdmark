class_name Morrigh
extends BossBase
## Boss 2: Morrigh the Rune-Eater (dungeon spec). Tests what you cast and when.
## Devour eats the last ability that hit her and throws it back, empowered.
## Solo variant: Devour only (no Feast), rebound +25%, Blood Scrawl does not stack.

var _last_hit_name: String = ""
var _last_hit_id: StringName = &""
var _last_hit_small: bool = true
var _last_hit_time: float = -10.0
var _last_hit_amount: float = 0.0
var _glyphs: Array[HungryGlyph] = []
var _gorge_started: bool = false
var devours: int = 0


func _make_model() -> CharacterModel:
	return MorrighModel.new().build(body_color)


func _model() -> MorrighModel:
	return model as MorrighModel


func _start_timers() -> void:
	timers[&"devour"] = f("first_devour")
	timers[&"glyphs"] = f("first_glyphs")
	timers[&"blood_scrawl"] = f("blood_scrawl_interval")
	timers[&"hex"] = f("first_hex")


func phase_name() -> String:
	var t := ""
	if timers.has(&"devour") and not is_casting():
		t = "Devour in %ds" % int(ceil(timers[&"devour"]))
	return t


func _on_damaged(hit: HitInfo) -> void:
	super._on_damaged(hit)
	var now := Game.time
	# A spender lands several strikes at once: count them as one meal.
	if hit.ability_id == _last_hit_id and hit.ability_id != &"" and now - _last_hit_time < 0.3:
		_last_hit_amount += hit.amount
	else:
		_last_hit_amount = hit.amount
	_last_hit_id = hit.ability_id
	_last_hit_name = hit.ability_name
	_last_hit_small = hit.is_small
	_last_hit_time = now


func _boss_tick(delta: float, p: Player) -> void:
	if not is_casting():
		face_toward(p.global_position)
	# Rune-Hex: her ranged auto attack.
	if every(&"hex", f("hex_interval")) and not is_casting():
		_model().hex_flick()
		Fx.lightning(get_parent(), _model().marker_position(&"mouth"), p.center(), Color(0.7, 0.3, 0.8), 0.06)
		p.take_damage(dmg(f("hex_damage")), &"shadow", "Rune-Hex")
	if not _gorge_started and health / max_health <= f("gorge_threshold"):
		_gorge_started = true
		timers[&"gorge"] = 0.0
	if _gorge_started and every(&"gorge", f("gorge_interval")):
		_gorge()
	if is_casting():
		return
	if every(&"devour", f("devour_interval")):
		Game.announce("Morrigh begins to Devour! Make your last hit a small one.", Color(0.85, 0.4, 1.0))
		start_cast("Devour", f("devour_cast"), false, _devour)
		_model().devour_inhale(f("devour_cast"), arena_radius)
		# A slow pull toward her that never interrupts casting (models spec V8).
		p.drift_toward(global_position, f("devour_pull_speed"), f("devour_pull_stop_distance"), f("devour_cast"))
		return
	if every(&"glyphs", f("glyphs_interval")):
		_spawn_glyphs()
		return
	if every(&"blood_scrawl", f("blood_scrawl_interval")):
		p.auras.apply(&"blood_scrawl", f("blood_scrawl_seconds"))
		Game.log_text("Morrigh scrawls blood runes on you (bleed).")


func _devour() -> void:
	_model().devour_snap()
	devours += 1
	if _last_hit_name == "" or Game.time - _last_hit_time > f("devour_memory_seconds"):
		Game.announce("Morrigh finds nothing to eat.", Color(0.8, 0.8, 0.8))
		event.emit(&"ability_devoured", {"small": true})
		return
	var eaten := _last_hit_name
	var amount := _last_hit_amount
	var small := _last_hit_small
	event.emit(&"ability_devoured", {"small": small, "name": eaten})
	Game.announce("Morrigh devours your %s!" % eaten, Color(0.85, 0.4, 1.0))
	Fx.burst(get_parent(), center(), Color(0.6, 0.2, 0.8), 3.0, 0.8)
	var rebound := f("devour_rebound")
	var p := player()
	if p != null and p.auras.has(&"seers_blessing"):
		rebound -= f("seers_blessing_rebound_cut")
	await get_tree().create_timer(f("devour_rebound_delay")).timeout
	if is_dead or not is_engaged:
		return
	p = player()
	if p == null or p.is_dead:
		return
	_model().spit_back()
	Fx.lightning(get_parent(), _model().marker_position(&"mouth"), p.center(), Color(0.85, 0.4, 1.0), 0.2)
	p.take_damage(amount * (1.0 + rebound), &"shadow", "Devoured " + eaten)


func _spawn_glyphs() -> void:
	Game.announce("Hungry Glyphs appear! Grab them before Morrigh does.", Color(0.9, 0.8, 1.0))
	for i in int(f("glyph_count")):
		var g := HungryGlyph.new()
		# A free rune of your own class (dungeon spec: "a free rune of your class").
		var p := player()
		g.rune = p.combat.rune_types.pick_random() if p != null and p.combat != null else &"spark"
		get_parent().add_child(g)
		var a := randf() * TAU
		var r := randf_range(5.0, 11.0)
		g.global_position = arena_center + Vector3(cos(a) * r, 0, sin(a) * r)
		_glyphs.append(g)
		track(g)


func _gorge() -> void:
	var eaten := 0
	for g in _glyphs:
		if is_instance_valid(g):
			eaten += 1
			Fx.lightning(get_parent(), g.global_position, _model().marker_position(&"mouth"), Color(0.85, 0.4, 1.0), 0.15)
			g.queue_free()
	_glyphs.clear()
	if eaten > 0:
		_model().gorge()
		heal(max_health * f("gorge_heal_per_glyph") * eaten)
		Game.announce("Morrigh gorges on %d glyph%s and heals!" % [eaten, "" if eaten == 1 else "s"], Color(0.85, 0.4, 1.0))


func _die() -> void:
	var p := player()
	if p != null:
		p.stop_drift()
	super._die()


func _on_reset() -> void:
	var p := player()
	if p != null:
		p.stop_drift()
	_glyphs.clear()
	_gorge_started = false
	_last_hit_name = ""
	devours = 0
