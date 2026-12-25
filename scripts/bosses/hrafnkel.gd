class_name Hrafnkel
extends BossBase
## Boss 3: Hrafnkel the Unwritten, Barrow King (dungeon spec). Solo variant:
## hand graves snatch the Hunt Rune, no Soul Urn, Judgment is a dodgeable strike,
## 3 Name Runes carried one at a time, 1 Drowned Huscarl.

const GHOST := "res://data/enemies/hunt_ghost.tres"
const HUSCARL := "res://data/enemies/drowned_huscarl.tres"

var graves: Array[Grave] = []
var stones: Array[Node3D] = []
var water: WaterZone
var runestone: Runestone
var _rune_pickup: RunePickup = null
var _rune_in_play: bool = false
var _rune_ever_picked: bool = false
var _huscarls_spawned: bool = false
var _phase3_time: float = 0.0
var names_carved: int = 0
var named: bool = false
var unwritten: bool = false
var _hunt_wave: int = 0
var _name_pickups: Array[RunePickup] = []


func _make_model() -> CharacterModel:
	return HrafnkelModel.new().build(body_color)


func _model() -> HrafnkelModel:
	return model as HrafnkelModel


func name_rune_count() -> int:
	return int(f("name_runes"))


func incoming_damage_multiplier(hit: HitInfo) -> float:
	var m := super.incoming_damage_multiplier(hit)
	var p := player()
	if p != null and p.carrying == &"hunt_rune":
		m *= 1.0 + f("hunt_rune_bonus")
	if named:
		m *= 1.0 + f("named_damage_taken_bonus")
	return m


func phase_name() -> String:
	match phase:
		1:
			return "Phase 1: Low tide"
		2:
			return "Phase 2: High tide (stand on the raised stones)"
		_:
			var left := maxf(f("unwriting_seconds") - (fight_time() - _phase3_time), 0.0)
			if named:
				return "Phase 3: NAMED, +%d%% damage taken" % _percent("named_damage_taken_bonus")
			if unwritten:
				return "Phase 3: UNWRITTEN! Burn him down. Hunt wave %d" % _hunt_wave
			return "Phase 3: Carve his name! %d/%d carved, Unwriting in %ds" % [names_carved, name_rune_count(), int(left)]


func _percent(key: String) -> int:
	return roundi(f(key) * 100.0)


func _start_timers() -> void:
	timers[&"blade"] = f("first_blade")
	timers[&"stormbrand"] = f("first_stormbrand")
	timers[&"bindrune"] = f("first_bindrune")
	timers[&"call_hunt"] = f("call_hunt_interval")
	timers[&"ghost"] = f("ghost_interval")
	_drop_hunt_rune()
	Game.announce("The Hunt Rune appears! Carry it: Hrafnkel takes +%d%% damage, but the Wild Hunt chases you." % _percent("hunt_rune_bonus"), Color(0.5, 1.0, 0.6))


func _boss_tick(delta: float, p: Player) -> void:
	var dmg_mult := 1.0 - f("damage_lost_per_name") * names_carved
	if unwritten:
		dmg_mult = f("unwritten_damage_multiplier")
	melee(delta, p, f("melee_damage") * dmg_mult)
	# Phase changes
	if phase == 1 and health / max_health <= f("huscarls_threshold") and not _huscarls_spawned:
		_huscarls_spawned = true
		_spawn_huscarls()
	if phase == 1 and health / max_health <= f("phase_2_threshold"):
		_enter_phase_2()
	elif phase == 2 and health / max_health <= f("phase_3_threshold"):
		_enter_phase_3()
	if phase == 3 and not named and not unwritten and fight_time() - _phase3_time >= f("unwriting_seconds"):
		_unwriting()
	if unwritten and every(&"unwriting_wave", f("unwriting_wave_interval")):
		_hunt_wave += 1
		for i in _hunt_wave:
			_spawn_ghost(p)
		Game.log_text("The Wild Hunt grows: %d ghost%s." % [_hunt_wave, "" if _hunt_wave == 1 else "s"])
	# Ghosts chase whoever carries a rune.
	if p.carrying != &"" and every(&"ghost", f("ghost_interval")):
		_spawn_ghost(p)
	if phase < 3 and every(&"call_hunt", f("call_hunt_interval")):
		_call_the_hunt(p)
	if every(&"bindrune", f("bindrune_interval")):
		p.auras.apply(&"bindrune_seal", f("bindrune_seconds"))
		Game.announce("Bindrune Seal! Step onto any grave within %ds or be Bound." % int(f("bindrune_seconds")), Color(1.0, 0.85, 0.3))
	if phase >= 2 and every(&"judgment", f("judgment_interval")):
		_judgment(p)
	if phase == 2 and every(&"tidal_crown", f("tidal_crown_interval")):
		_tidal_crown()
	if is_casting():
		return
	if every(&"blade", f("blade_interval")):
		face_toward(p.global_position)
		track(Telegraph.cone(get_parent(), global_position, forward(), f("blade_range"), f("blade_angle"), f("blade_cast"), _blade_hit.bind(dmg_mult)))
		_model().windup_blade(f("blade_cast"))
		start_cast("Unwritten Blade", f("blade_cast"), false, Callable())
		return
	if every(&"stormbrand", f("stormbrand_interval")):
		_stormbrand(p)
		if phase == 2:
			get_tree().create_timer(f("stormbrand_repeat_delay")).timeout.connect(func() -> void:
				var pp := player()
				if pp != null and not pp.is_dead and is_engaged and not is_dead:
					_stormbrand(pp))


func _blade_hit(t: Telegraph, mult: float) -> void:
	_model().sweep_blade()
	var p := player()
	if p != null and t.contains(p.global_position):
		p.take_damage(dmg(f("blade_damage")) * mult, &"physical", "Unwritten Blade")


func _stormbrand(p: Player) -> void:
	_model().call_storm()
	track(Telegraph.circle(get_parent(), p.global_position, f("stormbrand_radius"), f("stormbrand_delay"), _stormbrand_hit, Color(1.0, 0.9, 0.3)))


func _stormbrand_hit(t: Telegraph) -> void:
	Fx.lightning(get_parent(), t.global_position + Vector3(0, 15, 0), t.global_position, Fx.LIGHTNING_COLOR, 0.2)
	var p := player()
	if p != null and not p.is_dead and t.contains(p.global_position):
		if p.is_soaked():
			event.emit(&"stormbrand_hit_soaked", {})
		p.take_damage(dmg(f("stormbrand_damage")), &"lightning", "Stormbrand")


func _judgment(p: Player) -> void:
	p.auras.apply(&"judgment", f("judgment_delay"))
	Game.announce("Judgment of the Dead! Move out of the circle.", Color(1.0, 0.4, 0.3))
	face_toward(p.global_position)
	_model().point_judgment()
	track(Telegraph.circle(get_parent(), p.global_position, f("judgment_radius"), f("judgment_delay"), _judgment_hit, Color(0.9, 0.9, 1.0)))


func _judgment_hit(t: Telegraph) -> void:
	Fx.lightning(get_parent(), t.global_position + Vector3(0, 15, 0), t.global_position, Color(0.9, 0.9, 1.0), 0.3)
	var p := player()
	if p != null and not p.is_dead and t.contains(p.global_position):
		p.take_damage(dmg(f("judgment_damage")), &"shadow", "Judgment of the Dead")


func _tidal_crown() -> void:
	Game.announce("Tidal Crown! Get onto a raised stone!", Color(0.4, 0.7, 1.0))
	_model().raise_tide(f("tidal_crown_delay"))
	get_tree().create_timer(f("tidal_crown_delay")).timeout.connect(func() -> void:
		if is_dead or not is_engaged:
			return
		Fx.disc(get_parent(), arena_center, arena_radius, Fx.WATER_COLOR, 0.8)
		var p := player()
		if p != null and not p.is_dead and not _on_stone(p.global_position):
			p.take_damage(dmg(f("tidal_crown_damage")), &"water", "Tidal Crown")
			p.knockback(global_position, f("tidal_crown_knockback")))


func _on_stone(pos: Vector3) -> bool:
	for s in stones:
		var local := pos - s.global_position
		if absf(local.x) <= 2.4 and absf(local.z) <= 2.4 and pos.y >= 0.4:
			return true
	return false


func _spawn_ghost(p: Player) -> void:
	var d := load(GHOST) as EnemyData
	var e := Enemy.from_data(d)
	get_parent().add_child(e)
	var a := randf() * TAU
	e.global_position = p.global_position + Vector3(cos(a), 0.0, sin(a)) * f("ghost_spawn_distance") + Vector3(0, 0.2, 0)
	e.spawn_position = e.global_position
	e.engage()
	track(e)


func _spawn_huscarls() -> void:
	Game.announce("Drowned Huscarls walk out of the water!", Color(0.5, 0.8, 1.0))
	var n := int(f("huscarls"))
	var d := load(HUSCARL) as EnemyData
	for i in n:
		var e := Enemy.from_data(d)
		get_parent().add_child(e)
		e.global_position = arena_center + Vector3((i - (n - 1) * 0.5) * minf(6.0, 24.0 / n), 0.2, 14)
		e.spawn_position = e.global_position
		e.engage()
		track(e)


func _drop_hunt_rune() -> void:
	if _rune_pickup != null and is_instance_valid(_rune_pickup):
		return
	_rune_pickup = RunePickup.new()
	_rune_pickup.kind = &"hunt_rune"
	get_parent().add_child(_rune_pickup)
	var a := randf() * TAU
	_rune_pickup.global_position = arena_center + Vector3(cos(a) * 6.0, 0.0, sin(a) * 6.0)
	_rune_pickup.picked.connect(func(_pk: RunePickup) -> void: on_rune_picked())
	track(_rune_pickup)
	_rune_in_play = true


func _call_the_hunt(p: Player) -> void:
	if p.carrying == &"hunt_rune":
		Game.announce("Call the Hunt! More ghosts join the chase.", Color(0.5, 1.0, 0.6))
		for i in int(f("call_hunt_ghosts")):
			_spawn_ghost(p)
		return
	var on_grave := false
	for g in graves:
		if g.holds_rune:
			on_grave = true
	if not on_grave and (_rune_pickup == null or not is_instance_valid(_rune_pickup)):
		Game.announce("Call the Hunt! A new Hunt Rune appears.", Color(0.5, 1.0, 0.6))
		_drop_hunt_rune()


func on_rune_picked() -> void:
	_rune_ever_picked = true
	Game.log_text("You carry the Hunt Rune. Hrafnkel takes +%d%% damage; the Hunt is coming." % _percent("hunt_rune_bonus"))


func on_rune_set_down() -> void:
	_despawn_ghosts()
	Game.log_text("You set the Hunt Rune down in a grave. The ghosts fade.")
	if phase < 3:
		event.emit(&"hunt_rune_dropped", {})


func on_rune_snatched() -> void:
	_despawn_ghosts()
	_rune_in_play = false
	Game.announce("Skeletal hands snatch the Hunt Rune!", Color(0.9, 0.9, 0.8))
	if phase < 3:
		event.emit(&"hunt_rune_dropped", {})


func _despawn_ghosts() -> void:
	for n in _spawned:
		if is_instance_valid(n) and n is Enemy and (n as Enemy).data.id == &"hunt_ghost":
			(n as Enemy)._fade()


func _enter_phase_2() -> void:
	phase = 2
	permanently_soaked = true
	Game.announce("Phase 2: the tomb floods! Only the raised stones stay dry.", Color(0.4, 0.7, 1.0))
	if water != null:
		water.set_level(f("high_tide_level"), 2.5)
	for g in graves:
		g.flooded = not _on_stone(g.global_position + Vector3(0, 0.7, 0))
		if g.flooded and g.holds_rune:
			g.holds_rune = false
			_drop_hunt_rune()
	timers[&"tidal_crown"] = f("first_tidal_crown")
	timers[&"judgment"] = f("first_judgment")


func _enter_phase_3() -> void:
	phase = 3
	permanently_soaked = false
	_phase3_time = fight_time()
	Game.announce("Phase 3: The Unwritten Name! Carry the Name Runes to his runestone and carve them (%s)." % Settings.key_for(&"interact"), Color(1.0, 0.85, 0.3))
	if water != null:
		water.set_level(f("low_tide_level"), 2.5)
	for g in graves:
		g.holds_rune = false
		g.flooded = false
	if _rune_pickup != null and is_instance_valid(_rune_pickup):
		_rune_pickup.queue_free()
	runestone.active = true
	runestone.set_grooves(name_rune_count())
	var p := player()
	var to_spawn := name_rune_count()
	if p != null and p.carrying == &"hunt_rune":
		p.carrying = &"name_rune"
		to_spawn -= 1
		Game.log_text("The Hunt Rune shatters into the first Name Rune, already in your hands.")
	_spawn_name_runes(to_spawn)


func _spawn_name_runes(n: int) -> void:
	for i in n:
		var r := RunePickup.new()
		r.kind = &"name_rune"
		get_parent().add_child(r)
		var a := TAU * i / maxf(n, 1) + randf() * 0.5
		r.global_position = arena_center + Vector3(cos(a) * 13.0, 0.0, sin(a) * 13.0)
		track(r)
		_name_pickups.append(r)


func on_name_carved() -> void:
	names_carved += 1
	event.emit(&"name_rune_carved", {"count": names_carved, "time": fight_time() - _phase3_time})
	if names_carved >= name_rune_count():
		named = true
		Game.announce("His name is written! Hrafnkel is NAMED and takes %d%% more damage!" % _percent("named_damage_taken_bonus"), Color(1.0, 0.85, 0.3))
		event.emit(&"name_complete", {"time": fight_time() - _phase3_time})
	else:
		Game.announce("Name Rune carved (%d/%d). His blows weaken." % [names_carved, name_rune_count()], Color(1.0, 0.85, 0.3))


## Soft wipe: his name is gone for good. He rages, and the Wild Hunt comes in growing waves
## (1 ghost, then 2, then 3...) every few seconds until he dies or you do.
func _unwriting() -> void:
	unwritten = true
	names_carved = 0
	runestone.reset_carving()
	runestone.active = false
	Game.announce("UNWRITING! His name is lost. Hrafnkel rages and the Wild Hunt rises. Burn him down!", Color(1.0, 0.3, 0.3))
	var p := player()
	if p != null and p.carrying == &"name_rune":
		p.carrying = &""
	for r in _name_pickups:
		if is_instance_valid(r):
			r.queue_free()
	_name_pickups.clear()
	_hunt_wave = 0
	timers[&"unwriting_wave"] = 0.0


func _on_reset() -> void:
	var p := player()
	if p != null:
		p.carrying = &""
	permanently_soaked = false
	_rune_in_play = false
	_rune_ever_picked = false
	_huscarls_spawned = false
	names_carved = 0
	named = false
	unwritten = false
	_hunt_wave = 0
	_name_pickups.clear()
	if water != null:
		water.set_level(f("low_tide_level"), 1.0)
	for g in graves:
		g.holds_rune = false
		g.flooded = false
	if runestone != null:
		runestone.active = false
		runestone.reset_carving()


func _die() -> void:
	var p := player()
	if p != null:
		p.carrying = &""
	if water != null:
		water.set_level(f("low_tide_level"), 2.0)
	if runestone != null:
		runestone.active = false
	super._die()
	Game.announce("\"Written... at last.\"  Hrafnkel's name glows whole on the stone.", Color(1.0, 0.9, 0.5))
