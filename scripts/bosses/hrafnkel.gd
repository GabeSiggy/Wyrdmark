class_name Hrafnkel
extends BossBase
## Boss 3: Hrafnkel the Unwritten, Barrow King (dungeon spec).
## Solo: hand graves snatch the Hunt Rune, no Soul Urn, Judgment is a dodgeable strike, 3 Name Runes,
## 1 Drowned Huscarl. Groups: the hands are enemies that rise into skeletons (D21), the dead leave a Soul
## Urn their friends can smash (D23), Judgment picks the top damage dealer (D24), Stormbrand chains (D6).

const GHOST := "res://data/enemies/hunt_ghost.tres"
const HUSCARL := "res://data/enemies/drowned_huscarl.tres"
const SHIELDBEARER := "res://data/enemies/huscarl_shieldbearer.tres"
const SKELETON := "res://data/enemies/barrow_skeleton.tres"
const HANDS := "res://data/enemies/grave_hands.tres"
const URN := "res://data/enemies/soul_urn.tres"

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
## Groups: urns by the dead member's network id. A swallowed spirit leaves null behind.
var _urns: Dictionary = {}
## Damage each member dealt lately, for Judgment: network id -> Array of [time, amount].
var _dealt: Dictionary = {}
## The last place a carried rune was seen, and how long one has been missing.
var _rune_seen_at: Vector3
var _rune_missing: float = 0.0
var _rune_carried: bool = false


func _make_model() -> CharacterModel:
	return HrafnkelModel.new().build(body_color)


func _model() -> HrafnkelModel:
	return model as HrafnkelModel


func name_rune_count() -> int:
	return int(f("name_runes"))


func incoming_damage_multiplier(hit: HitInfo) -> float:
	var m := super.incoming_damage_multiplier(hit)
	if not _carriers(&"hunt_rune").is_empty():
		m *= 1.0 + f("hunt_rune_bonus")
	if named:
		m *= 1.0 + f("named_damage_taken_bonus")
	return m


## Living members holding this rune (or any rune, with &"").
func _carriers(what: StringName = &"") -> Array[Player]:
	var out: Array[Player] = []
	for m in party():
		if m.carrying != &"" and (what == &"" or m.carrying == what):
			out.append(m)
	return out


func is_group() -> bool:
	return Game.party_size >= 2


func net_info() -> Dictionary:
	var info := super.net_info()
	info["named"] = named
	return info


func apply_net_info(info: Dictionary) -> void:
	super.apply_net_info(info)
	named = info["named"]


func _on_damaged(hit: HitInfo) -> void:
	super._on_damaged(hit)
	var who := hit.source as Player
	if who != null:
		var list: Array = _dealt.get_or_add(who.peer_id, [])
		list.append([Game.time, hit.amount])


func phase_name() -> String:
	match phase:
		1:
			return "Phase 1: Low tide"
		2:
			return "Phase 2: High tide (stand on the raised stones)"
		_:
			var left := maxf(f("unwriting_seconds") - (fight_time() - _phase3_time), 0.0)
			if named:
				return "Phase 3: OATHBOUND, +%d%% damage taken" % _percent("named_damage_taken_bonus")
			if unwritten:
				return "Phase 3: UNSWORN! Burn him down. Hunt wave %d" % _hunt_wave
			return "Phase 3: Mend his vow! %d/%d mended, the Unswearing in %ds" % [names_carved, name_rune_count(), int(left)]


func _percent(key: String) -> int:
	return roundi(f(key) * 100.0)


func _start_timers() -> void:
	timers[&"blade"] = f("first_blade")
	timers[&"stormbrand"] = f("first_stormbrand")
	timers[&"bindrune"] = f("first_bindrune")
	timers[&"call_hunt"] = f("call_hunt_interval")
	timers[&"ghost"] = f("ghost_interval")
	timers[&"rise"] = f("first_rise")
	for g in graves:
		g.group_hands = is_group()
		if is_group() and g.is_hand_grave:
			_reach_out(g)
	_drop_hunt_rune()
	call_out("The Hunt's Vow appears! Carry it: Corran takes +%d%% damage, but the Wild Hunt chases you." % _percent("hunt_rune_bonus"), Color(0.5, 1.0, 0.6))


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
			_spawn_ghost(random_member())
		Game.log_text("The Wild Hunt grows: %d ghost%s." % [_hunt_wave, "" if _hunt_wave == 1 else "s"])
	# Ghosts chase whoever carries a rune.
	var carriers := _carriers()
	if not carriers.is_empty() and every(&"ghost", f("ghost_interval")):
		for m in carriers:
			_spawn_ghost(m)
	_find_lost_runes(delta)
	if is_group():
		_tick_urns()
	if is_group() and phase < 3 and every(&"rise", f("rise_interval")):
		_rise()
	runestone.pair_finish = f("pair_finish") > 0.0 and party().size() >= 2
	if phase < 3 and every(&"call_hunt", f("call_hunt_interval")):
		_call_the_hunt()
	if every(&"bindrune", f("bindrune_interval")):
		var sealed := random_member()
		sealed.auras.apply(&"bindrune_seal", f("bindrune_seconds"))
		sealed.tell("Binding Oath! %s within %ds or be Bound." % ["Get healed by a friend, or step onto any grave," if is_group() else "Step onto any grave", int(f("bindrune_seconds"))], Color(1.0, 0.85, 0.3))
		for m in party():
			if m != sealed:
				m.tell("A friend is sealed. A heal or a ward breaks it!", Color(1.0, 0.85, 0.3))
	if phase >= 2 and every(&"judgment", f("judgment_interval")):
		_judgment()
	if phase == 2 and every(&"tidal_crown", f("tidal_crown_interval")):
		_tidal_crown()
	if is_casting():
		return
	if every(&"blade", f("blade_interval")):
		face_toward(aim_target(p).global_position)
		track(Telegraph.cone(get_parent(), global_position, forward(), f("blade_range"), f("blade_angle"), f("blade_cast"), _blade_hit.bind(dmg_mult), data.shows_warning(&"blade")))
		pose_tell(&"windup_blade", {"seconds": f("blade_cast")})
		start_cast("Unsworn Blade", f("blade_cast"), false, Callable())
		return
	if every(&"stormbrand", f("stormbrand_interval")):
		_stormbrand()
		if phase == 2:
			get_tree().create_timer(f("stormbrand_repeat_delay")).timeout.connect(func() -> void:
				if is_engaged and not is_dead:
					_stormbrand())


func _blade_hit(t: Telegraph, mult: float) -> void:
	pose_tell(&"sweep_blade")
	hit_all_in(t, dmg(f("blade_damage")) * mult, &"physical", "Unsworn Blade")


## On someone at random. With two players it always hunts a rune carrier (dungeon spec, party of 2).
func _stormbrand() -> void:
	var prefer: Array[Player] = []
	if f("stormbrand_hunts_carrier") > 0.0:
		prefer = _carriers()
	var m := random_member(prefer)
	if m == null:
		return
	pose_tell(&"call_storm")
	track(Telegraph.circle(get_parent(), m.global_position, f("stormbrand_radius"), f("stormbrand_delay"), _stormbrand_hit, Color(1.0, 0.9, 0.3), data.shows_warning(&"stormbrand")))


func _stormbrand_hit(t: Telegraph) -> void:
	Fx.lightning(get_parent(), t.global_position + Vector3(0, 15, 0), t.global_position, Fx.LIGHTNING_COLOR, 0.2)
	var struck := Party.in_telegraph(get_tree(), t)
	if not is_group() and struck.any(func(m: Player) -> bool: return m.is_soaked()):
		event.emit(&"stormbrand_hit_soaked", {})
	# It leaps from Soaked player to Soaked player within reach (D6).
	var reached := struck.duplicate()
	var i := 0
	while i < reached.size():
		var from: Player = reached[i]
		i += 1
		if not from.is_soaked():
			continue
		for m in party():
			if not reached.has(m) and m.is_soaked() and _flat(m.global_position, from.global_position) <= f("stormbrand_chain_range"):
				reached.append(m)
				Fx.lightning(get_parent(), from.center(), m.center(), Fx.LIGHTNING_COLOR, 0.14)
				event.emit(&"stormbrand_chained", {})
	for m: Player in reached:
		m.take_damage(dmg(f("stormbrand_damage")), &"lightning", "Stormbrand")


## Whoever dealt the most damage lately (D24), or anyone if nobody has.
func judged_member() -> Player:
	var best: Player = null
	var best_sum := 0.0
	for m in party():
		var sum := 0.0
		var recent: Array = (_dealt.get(m.peer_id, []) as Array).filter(func(d: Array) -> bool: return Game.time - d[0] <= f("judgment_window"))
		_dealt[m.peer_id] = recent
		for d: Array in recent:
			sum += d[1]
		if sum > best_sum:
			best_sum = sum
			best = m
	return best if best != null else random_member()


## Solo: a circle you can step out of. In a group the smite finds the judged player wherever they stand,
## so they need a defensive, or the party takes turns at the top of the damage.
func _judgment() -> void:
	var m := judged_member()
	m.auras.apply(&"judgment", f("judgment_delay"))
	face_toward(m.global_position)
	pose_tell(&"point_judgment")
	if not is_group():
		call_out("Judgment of the Dead! Move out of the circle.", Color(1.0, 0.4, 0.3))
		track(Telegraph.circle(get_parent(), m.global_position, f("judgment_radius"), f("judgment_delay"), _judgment_hit, Color(0.9, 0.9, 1.0), data.shows_warning(&"judgment")))
		return
	call_out("Judgment of the Dead falls on the hardest hitter!", Color(1.0, 0.4, 0.3))
	m.tell("YOU are judged! Use a defensive!", Color(1.0, 0.3, 0.3))
	get_tree().create_timer(f("judgment_delay")).timeout.connect(func() -> void:
		if is_engaged and not is_dead and is_instance_valid(m) and not m.is_dead:
			Fx.lightning(get_parent(), m.global_position + Vector3(0, 15, 0), m.global_position, Color(0.9, 0.9, 1.0), 0.3)
			m.take_damage(dmg(f("judgment_damage")), &"shadow", "Judgment of the Dead"))


func _judgment_hit(t: Telegraph) -> void:
	Fx.lightning(get_parent(), t.global_position + Vector3(0, 15, 0), t.global_position, Color(0.9, 0.9, 1.0), 0.3)
	hit_all_in(t, dmg(f("judgment_damage")), &"shadow", "Judgment of the Dead")


func _tidal_crown() -> void:
	call_out("Tidal Crown! Get onto a raised stone!", Color(0.4, 0.7, 1.0))
	pose_tell(&"raise_tide", {"seconds": f("tidal_crown_delay")})
	get_tree().create_timer(f("tidal_crown_delay")).timeout.connect(func() -> void:
		if is_dead or not is_engaged:
			return
		Fx.disc(get_parent(), arena_center, arena_radius, Fx.WATER_COLOR, 0.8)
		for m in party():
			if not _on_stone(m.global_position):
				m.take_damage(dmg(f("tidal_crown_damage")), &"water", "Tidal Crown")
				m.knockback(global_position, f("tidal_crown_knockback")))


func _on_stone(pos: Vector3) -> bool:
	for s in stones:
		var local := pos - s.global_position
		if absf(local.x) <= 2.4 and absf(local.z) <= 2.4 and local.y >= 0.1:
			return true
	return false


## A ghost that hunts this member and nobody else.
func _spawn_ghost(m: Player) -> void:
	if m == null:
		return
	var a := randf() * TAU
	var e := spawn_add(load(GHOST) as EnemyData, m.global_position + Vector3(cos(a), 0.0, sin(a)) * f("ghost_spawn_distance") + Vector3(0, 0.2, 0))
	e.taunt_by(m, e.data.lifetime)


func _spawn_huscarls() -> void:
	call_out("Drowned Bell-Wardens walk out of the water!", Color(0.5, 0.8, 1.0))
	var n := int(f("huscarls"))
	for i in n:
		var shield := i < int(f("shieldbearers"))
		spawn_add(load(SHIELDBEARER if shield else HUSCARL) as EnemyData, arena_center + Vector3((i - (n - 1) * 0.5) * minf(6.0, 24.0 / n), 0.2, 14))
	if f("shieldbearers") > 0.0:
		call_out("One carries a shield: aimed abilities only hurt him from behind.", Color(0.5, 0.8, 1.0))


# ---------------------------------------------------------------- hand graves (D21, groups)

## Skeleton hands come out of this grave and hold it until they are killed.
func _reach_out(g: Grave) -> void:
	g.hands = spawn_add(load(HANDS) as EnemyData, g.global_position + Vector3(0, 0.05, 0))
	g.hands.died.connect(func(h: EnemyBase) -> void:
		if h.health <= 0.0 and is_engaged:
			Game.log_text("The hands crumble. That grave can hold the Hunt's Vow now."))


## Some hand graves start to Rise: kill the hands before the cast ends, or a skeleton climbs out.
func _rise() -> void:
	var open: Array[Grave] = graves.filter(func(g: Grave) -> bool: return g.is_hand_grave and not g.holds_rune and not (g.hands_out() and g.hands.is_casting()))
	open.shuffle()
	var rising := open.slice(0, int(f("rise_count")))
	for g: Grave in rising:
		if not g.hands_out():
			_reach_out(g)
		g.hands.start_cast("Rise", f("rise_cast"), false, _climb_out.bind(g))
	if not rising.is_empty():
		call_out("Something is climbing out of the graves! Kill the hands!", Color(0.9, 0.9, 0.7))


func _climb_out(g: Grave) -> void:
	if not is_engaged or is_dead:
		return
	var at := g.global_position + Vector3(0, 0.2, 0)
	g.hands.queue_free()
	g.hands = null
	Fx.burst(get_parent(), at + Vector3(0, 0.6, 0), Color(0.85, 0.85, 0.75), 2.0)
	spawn_add(load(SKELETON) as EnemyData, at)
	call_out("A Barrow Skeleton climbs out!", Color(1.0, 0.6, 0.4))
	event.emit(&"skeleton_rose", {})


func _bury_hands() -> void:
	for g in graves:
		if g.hands_out():
			g.hands.queue_free()
		g.hands = null


# ---------------------------------------------------------------- Soul Urns (D23, groups)

## A member who dies while others fight on leaves an urn. Its cast bar is the time left to smash it.
func _tick_urns() -> void:
	for m in Party.members(get_tree()):
		if not m.is_dead:
			if _urns.has(m.peer_id):
				var old := _urns[m.peer_id] as Enemy
				if old != null and is_instance_valid(old):
					old.queue_free()
				_urns.erase(m.peer_id)
		elif not _urns.has(m.peer_id) and not party().is_empty():
			_trap_spirit(m)


func _trap_spirit(m: Player) -> void:
	var urn := spawn_add(load(URN) as EnemyData, Vector3(m.global_position.x, 0.2, m.global_position.z))
	_urns[m.peer_id] = urn
	urn.start_cast("Spirit fading", f("urn_seconds"), false, _swallow.bind(m.peer_id))
	urn.died.connect(func(u: EnemyBase) -> void:
		if u.health <= 0.0 and is_engaged and is_instance_valid(m) and m.is_dead:
			m.revive(f("urn_revive_health"))
			call_out("The urn shatters and the spirit goes free!", Color(0.5, 1.0, 0.85)))
	call_out("A Soul Urn traps your friend's spirit! Smash it within %ds!" % int(f("urn_seconds")), Color(0.5, 1.0, 0.85))


func _swallow(peer: int) -> void:
	var urn := _urns.get(peer) as Enemy
	_urns[peer] = null
	if is_dead or not is_engaged or urn == null:
		return
	Fx.lightning(get_parent(), urn.center(), center(), Color(0.45, 1.0, 0.85), 0.25)
	urn.queue_free()
	heal(max_health * f("urn_heal"))
	call_out("Corran swallows the spirit and heals!", Color(1.0, 0.4, 0.4))


# ---------------------------------------------------------------- the runes

## A carrier who dies or leaves drops the rune: it comes back where they were last seen (D54).
func _find_lost_runes(delta: float) -> void:
	var held := _carriers()
	if not held.is_empty():
		_rune_seen_at = held[0].global_position
	var missing := false
	if phase < 3:
		missing = _rune_carried and held.is_empty()
	elif not named and not unwritten:
		var floor_runes := _name_pickups.filter(func(r: Variant) -> bool: return is_instance_valid(r) and not (r as Node).is_queued_for_deletion()).size()
		missing = floor_runes + held.size() + names_carved < name_rune_count()
	_rune_missing = _rune_missing + delta if missing else 0.0
	# Wait a moment, so a rune that is just changing hands online isn't taken for lost.
	if _rune_missing < 1.0:
		return
	_rune_missing = 0.0
	if phase < 3:
		_rune_carried = false
		_despawn_ghosts()
		event.emit(&"hunt_rune_dropped", {})
		_drop_hunt_rune(_rune_seen_at)
	else:
		_add_name_rune(_rune_seen_at)


func _drop_hunt_rune(at: Vector3 = Vector3.INF) -> void:
	if _rune_pickup != null and is_instance_valid(_rune_pickup):
		return
	_rune_pickup = RunePickup.new()
	_rune_pickup.kind = &"hunt_rune"
	get_parent().add_child(_rune_pickup)
	var a := randf() * TAU
	_rune_pickup.global_position = arena_center + Vector3(cos(a) * 6.0, 0.0, sin(a) * 6.0) if at == Vector3.INF else Vector3(at.x, arena_center.y, at.z)
	_rune_pickup.picked.connect(on_rune_picked)
	track(_rune_pickup)
	_rune_in_play = true


func _call_the_hunt() -> void:
	var carriers := _carriers(&"hunt_rune")
	if not carriers.is_empty():
		call_out("Call the Hunt! More ghosts join the chase.", Color(0.5, 1.0, 0.6))
		for i in int(f("call_hunt_ghosts")):
			_spawn_ghost(carriers[0])
		return
	var on_grave := false
	for g in graves:
		if g.holds_rune:
			on_grave = true
	if not on_grave and (_rune_pickup == null or not is_instance_valid(_rune_pickup)):
		call_out("Call the Hunt! A new Hunt's Vow appears.", Color(0.5, 1.0, 0.6))
		_drop_hunt_rune()


func on_rune_picked(by: Player) -> void:
	_rune_ever_picked = true
	_rune_carried = true
	_rune_missing = 0.0
	by.tell("You carry the Hunt's Vow. Corran takes +%d%% damage; the Hunt is coming." % _percent("hunt_rune_bonus"), Color(0.5, 1.0, 0.6))


func on_rune_set_down() -> void:
	_rune_carried = false
	_despawn_ghosts()
	Game.log_text("You set the Hunt's Vow down in a grave. The ghosts fade.")
	if phase < 3:
		event.emit(&"hunt_rune_dropped", {})


func on_rune_snatched() -> void:
	_rune_carried = false
	_despawn_ghosts()
	_rune_in_play = false
	call_out("Skeletal hands snatch the Hunt's Vow!", Color(0.9, 0.9, 0.8))
	if phase < 3:
		event.emit(&"hunt_rune_dropped", {})


func _despawn_ghosts() -> void:
	for n in _spawned:
		if is_instance_valid(n) and n is Enemy and (n as Enemy).data.id == &"hunt_ghost":
			(n as Enemy)._fade()


func _enter_phase_2() -> void:
	phase = 2
	permanently_soaked = true
	call_out("Phase 2: the tomb floods! Only the raised stones stay dry.", Color(0.4, 0.7, 1.0))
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
	call_out("Phase 3: The Broken Vow! Carry the Broken Vows to his Oathstone and swear them again ({interact}).", Color(1.0, 0.85, 0.3))
	if water != null:
		water.set_level(f("low_tide_level"), 2.5)
	for g in graves:
		g.holds_rune = false
		g.flooded = false
	if _rune_pickup != null and is_instance_valid(_rune_pickup):
		_rune_pickup.queue_free()
	runestone.active = true
	runestone.set_grooves(name_rune_count())
	_bury_hands()
	_rune_carried = false
	var to_spawn := name_rune_count()
	for m in _carriers(&"hunt_rune"):
		m.carry(&"name_rune")
		to_spawn -= 1
		m.tell("The Hunt's Vow shatters into the first Broken Vow, already in your hands.", Color(1.0, 0.85, 0.3))
	_spawn_name_runes(to_spawn)


func _spawn_name_runes(n: int) -> void:
	for i in n:
		var a := TAU * i / maxf(n, 1) + randf() * 0.5
		_add_name_rune(arena_center + Vector3(cos(a) * 13.0, 0.0, sin(a) * 13.0))


func _add_name_rune(at: Vector3) -> void:
	var r := RunePickup.new()
	r.kind = &"name_rune"
	get_parent().add_child(r)
	r.global_position = Vector3(at.x, arena_center.y, at.z)
	track(r)
	_name_pickups.append(r)


func on_name_carved() -> void:
	names_carved += 1
	event.emit(&"name_rune_carved", {"count": names_carved, "time": fight_time() - _phase3_time})
	if names_carved >= name_rune_count():
		named = true
		call_out("His vow is whole! Corran is OATHBOUND and takes %d%% more damage!" % _percent("named_damage_taken_bonus"), Color(1.0, 0.85, 0.3))
		event.emit(&"name_complete", {"time": fight_time() - _phase3_time})
	else:
		call_out("Broken Vow mended (%d/%d). His blows weaken." % [names_carved, name_rune_count()], Color(1.0, 0.85, 0.3))


## Soft wipe: his name is gone for good. He rages, and the Wild Hunt comes in growing waves
## (1 ghost, then 2, then 3...) every few seconds until he dies or you do.
func _unwriting() -> void:
	unwritten = true
	names_carved = 0
	runestone.reset_carving()
	runestone.active = false
	call_out("THE UNSWEARING! His vow is lost. Corran rages and the Wild Hunt rises. Burn him down!", Color(1.0, 0.3, 0.3))
	_empty_hands()
	for r in _name_pickups:
		if is_instance_valid(r):
			r.queue_free()
	_name_pickups.clear()
	_hunt_wave = 0
	timers[&"unwriting_wave"] = 0.0


func _empty_hands() -> void:
	for m in Party.members(get_tree()):
		if m.carrying != &"":
			m.carry(&"")


func _on_reset() -> void:
	_empty_hands()
	_urns.clear()
	_dealt.clear()
	_rune_carried = false
	_rune_missing = 0.0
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
		g.hands = null
	if runestone != null:
		runestone.active = false
		runestone.reset_carving()


func _die() -> void:
	if is_puppet():
		super._die()
		return
	_empty_hands()
	for m in Party.members(get_tree()):
		if m.is_dead:
			m.revive(f("urn_revive_health"))
	if water != null:
		water.set_level(f("low_tide_level"), 2.0)
	if runestone != null:
		runestone.active = false
	super._die()
	call_out("\"Sworn... at last.\"  Corran's vow glows whole on the stone.", Color(1.0, 0.9, 0.5))
