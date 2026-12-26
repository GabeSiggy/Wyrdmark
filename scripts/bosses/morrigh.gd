class_name Morrigh
extends BossBase
## Boss 2: Morrigh the Rune-Eater (dungeon spec). Tests what you cast and when.
## Devour eats the last ability that hit her and throws it back, empowered.
## Solo: Devour only, rebound +25%, Blood Scrawl does not stack.
## Groups also get Feast (D11): for 5s she eats every ability anyone uses, then the damage comes back
## at everyone, and so does the healing. Hold your attacks and pour in the heals.

var _last_hit_name: String = ""
var _last_hit_id: StringName = &""
var _last_hit_small: bool = true
var _last_hit_time: float = -10.0
var _last_hit_amount: float = 0.0
var _glyphs: Array[HungryGlyph] = []
var _gorge_started: bool = false
var devours: int = 0
## Feast in progress: when it began to count, and what she has eaten so far.
var _feasting: bool = false
var _feast_from: float = 0.0
var _feast_damage: float = 0.0
var _feast_healing: float = 0.0
var feasts: int = 0


func _make_model() -> CharacterModel:
	return MorrighModel.new().build(body_color)


func _model() -> MorrighModel:
	return model as MorrighModel


func _start_timers() -> void:
	timers[&"devour"] = f("first_devour")
	timers[&"glyphs"] = f("first_glyphs")
	timers[&"blood_scrawl"] = f("blood_scrawl_interval")
	timers[&"hex"] = f("first_hex")
	timers[&"feast"] = f("first_feast")


func phase_name() -> String:
	var t := ""
	if timers.has(&"devour") and not is_casting():
		t = "Devour in %ds" % int(ceil(maxf(timers[&"devour"], 0.0)))
		if has_feast():
			t += "   Feast in %ds" % int(ceil(maxf(timers[&"feast"], 0.0)))
	elif _feasting:
		t = "FEAST! Stop attacking, heal!"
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
	if _feasting and now >= _feast_from and hit.amount > 0.0:
		_feast_damage += hit.amount
		if hit.ability_id != &"" and not hit.is_small:
			event.emit(&"feast_fed", {"name": hit.ability_name})


## Feast is a group move: the boss data only gives it an interval for 2 players and up.
func has_feast() -> bool:
	return f("feast_interval") > 0.0


func on_party_healed(healed: float) -> void:
	if _feasting:
		_feast_healing += healed


func _boss_tick(delta: float, p: Player) -> void:
	var prey := aim_target(p)
	if not is_casting():
		face_toward(prey.global_position)
	# Rune-Hex: her ranged auto attack.
	if every(&"hex", f("hex_interval")) and not is_casting():
		pose_tell(&"hex_flick")
		Fx.lightning(get_parent(), _model().marker_position(&"mouth"), prey.center(), Color(0.7, 0.3, 0.8), 0.06)
		prey.take_damage(dmg(f("hex_damage")), &"shadow", "Rune-Hex")
	if not _gorge_started and health / max_health <= f("gorge_threshold"):
		_gorge_started = true
		timers[&"gorge"] = 0.0
	if _gorge_started and every(&"gorge", f("gorge_interval")):
		_gorge()
	if is_casting():
		return
	if has_feast() and every(&"feast", f("feast_interval")):
		_begin_feast()
		return
	if every(&"devour", f("devour_interval")):
		call_out("Morrigh begins to Devour! Make your last hit a small one.", Color(0.85, 0.4, 1.0))
		start_cast("Devour", f("devour_cast"), false, _devour)
		pose_tell(&"devour_inhale", {"seconds": f("devour_cast"), "radius": arena_radius})
		# A slow pull toward her that never interrupts casting (models spec V8).
		for m in party():
			m.drift_toward(global_position, f("devour_pull_speed"), f("devour_pull_stop_distance"), f("devour_cast"))
		return
	if every(&"glyphs", f("glyphs_interval")):
		_spawn_glyphs()
		return
	if every(&"blood_scrawl", f("blood_scrawl_interval")):
		_blood_scrawl()


## Solo it is one bleed that never stacks. In a group it grows until Feast ends.
func _blood_scrawl() -> void:
	for m in party():
		var strength := minf(m.auras.value(&"blood_scrawl") + f("blood_scrawl_strength"), f("blood_scrawl_max"))
		m.auras.apply(&"blood_scrawl", f("blood_scrawl_seconds"), strength)
	Game.log_text("Morrigh scrawls blood runes (bleed).")


# ---------------------------------------------------------------- Feast (D11, groups only)

func _begin_feast() -> void:
	feasts += 1
	_feasting = true
	_feast_damage = 0.0
	_feast_healing = 0.0
	# Shots already in the air when she opens her mouth don't count.
	_feast_from = Game.time + f("feast_grace_seconds")
	var seconds := f("feast_cast")
	if party().any(func(m: Player) -> bool: return m.auras.has(&"seers_blessing")):
		seconds -= f("seers_blessing_feast_cut")
	call_out("FEAST! Stop attacking! Healers, pour it in!", Color(1.0, 0.35, 0.8))
	start_cast("Feast", seconds, false, _end_feast)
	pose_tell(&"devour_inhale", {"seconds": seconds, "radius": arena_radius})


func _end_feast() -> void:
	_feasting = false
	pose_tell(&"devour_snap")
	# A breath before she can Devour, so nobody is asked to do both at once.
	timers[&"devour"] = maxf(timers[&"devour"], f("feast_devour_gap"))
	var damage := _feast_damage * (1.0 + f("feast_damage_return"))
	var healing := _feast_healing * f("feast_heal_return")
	await get_tree().create_timer(f("devour_rebound_delay")).timeout
	if is_dead or not is_engaged:
		return
	pose_tell(&"spit_back")
	var fed := damage >= 1.0
	call_out("Morrigh spits it all back!" if fed else "Morrigh goes hungry!", Color(1.0, 0.35, 0.8) if fed else Color(0.6, 1.0, 0.7))
	for m in party():
		m.auras.remove(&"blood_scrawl")
		if fed:
			Fx.lightning(get_parent(), _model().marker_position(&"mouth"), m.center(), Color(0.85, 0.4, 1.0), 0.2)
			m.take_damage(damage, &"shadow", "Morrigh's Feast")
		if healing >= 1.0:
			Fx.burst(get_parent(), m.center(), Color(0.5, 1.0, 0.5), 1.6)
			m.receive_heal(healing)


func _devour() -> void:
	pose_tell(&"devour_snap")
	devours += 1
	if _last_hit_name == "" or Game.time - _last_hit_time > f("devour_memory_seconds"):
		call_out("Morrigh finds nothing to eat.", Color(0.8, 0.8, 0.8))
		event.emit(&"ability_devoured", {"small": true})
		return
	var eaten := _last_hit_name
	var amount := _last_hit_amount
	var small := _last_hit_small
	event.emit(&"ability_devoured", {"small": small, "name": eaten})
	call_out("Morrigh devours your %s!" % eaten, Color(0.85, 0.4, 1.0))
	Fx.burst(get_parent(), center(), Color(0.6, 0.2, 0.8), 3.0, 0.8)
	var rebound := f("devour_rebound")
	if party().any(func(m: Player) -> bool: return m.auras.has(&"seers_blessing")):
		rebound -= f("seers_blessing_rebound_cut")
	await get_tree().create_timer(f("devour_rebound_delay")).timeout
	if is_dead or not is_engaged:
		return
	pose_tell(&"spit_back")
	for m in party():
		Fx.lightning(get_parent(), _model().marker_position(&"mouth"), m.center(), Color(0.85, 0.4, 1.0), 0.2)
		m.take_damage(amount * (1.0 + rebound), &"shadow", "Devoured " + eaten)


func _spawn_glyphs() -> void:
	call_out("Hungry Glyphs appear! Grab them before Morrigh does.", Color(0.9, 0.8, 1.0))
	for i in int(f("glyph_count")):
		var g := HungryGlyph.new()
		g.pick = randi() % 60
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
		pose_tell(&"gorge")
		heal(max_health * f("gorge_heal_per_glyph") * eaten)
		call_out("Morrigh gorges on %d glyph%s and heals!" % [eaten, "" if eaten == 1 else "s"], Color(0.85, 0.4, 1.0))


func _die() -> void:
	if not is_puppet():
		_let_go()
	super._die()


func _on_reset() -> void:
	_let_go()
	_feasting = false
	feasts = 0
	_glyphs.clear()
	_gorge_started = false
	_last_hit_name = ""
	devours = 0


func _let_go() -> void:
	for m in Party.members(get_tree()):
		m.stop_drift()
		m.auras.remove(&"blood_scrawl")
