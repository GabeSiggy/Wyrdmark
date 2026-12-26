class_name Lanthorn
extends BogBoss
## Boss 1 of Wispmire Hollow: Old Lanthorn the Wisp-Herder (Wispmire spec, W8 and W9). He puts his own
## light out, walks off into the dark and stands among false copies of himself.
## Groups: Lantern Leash, one member carries the only light. Three and more: false lights must be popped
## with aimed abilities before they burst. Numbers: data/dungeons/wispmire/bosses/lanthorn.tres.

enum Mode { FIGHT, SNUFFED, HIDING }

const FALSE_LIGHT := "res://data/enemies/false_lantern.tres"
const HERD_WISP := "res://data/enemies/herd_wisp.tres"

## Where the ring's stone half lies (x and z). Mire Ring sinks it strip by strip.
var stone_half: Rect2 = Rect2()
var mode: Mode = Mode.FIGHT
var sunk: int = 0
var _spots: Array[Vector3] = []
var _hide_spot: Vector3
var _falses: Array[EnemyBase] = []
var _time_left: float = 0.0
var _step_timer: float = 0.0
## Lantern Leash: who carries the light, for how long, and how long each friend has been too far off.
var _bearer: Player = null
var _leash_left: float = 0.0
var _apart: Dictionary = {}
var _blob: MeshInstance3D


func _init() -> void:
	leaves_behind = [&"dazzled", &"lantern_leash"]


func _ready() -> void:
	super._ready()
	# The tell of the real one: he has a shadow, false lights don't.
	_blob = Fx.puff(self, Vector3(0, 0.08, 0), 4.2, Color(0, 0, 0, 0.8))
	var m := _blob.material_override as BaseMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	_blob.rotation_degrees.x = -90.0


func _process(delta: float) -> void:
	super._process(delta)
	_blob.visible = not is_dead and not auras.has(&"snuffed")


func phase_name() -> String:
	match mode:
		Mode.SNUFFED:
			return "He walks in the dark"
		Mode.HIDING:
			return "Find the one with a shadow!"
	if sunk > 0:
		return "The ring sinks: %d stones left" % (lamps.size() - sunk)
	return "Snuff in %ds" % int(ceil(maxf(timers.get(&"snuff", 0.0), 0.0)))


func _start_timers() -> void:
	timers[&"sweep"] = f("first_sweep")
	timers[&"snuff"] = f("first_snuff")
	timers[&"herd"] = f("first_herd")


func _boss_tick(delta: float, p: Player) -> void:
	_tick_leash(delta)
	if health / max_health <= f("mire_ring_threshold"):
		_mire_ring()
	match mode:
		Mode.SNUFFED:
			_walk_unseen(delta)
			return
		Mode.HIDING:
			_time_left -= delta
			if _time_left <= 0.0:
				_lights_out()
			return
	melee(delta, p, f("swing_damage"), f("swing_interval"))
	if is_casting():
		return
	if every(&"snuff", f("snuff_interval")):
		_begin_snuff()
	elif every(&"herd", f("herd_interval")):
		_herd()
	elif _flat(global_position, aim_target(p).global_position) <= f("sweep_radius") and every(&"sweep", f("sweep_interval")):
		_warn(Telegraph.cone(get_parent(), global_position, aim_target(p).global_position - global_position, f("sweep_radius"), f("sweep_angle"), f("crook_sweep_cast"), _sweep_done, data.shows_warning(&"crook_sweep")), "Crook Sweep", f("crook_sweep_cast"))


# ---------------------------------------------------------------- Crook Sweep and Herd

func _sweep_done(t: Telegraph) -> void:
	pose_tell(&"release_special")
	for m in hit_all_in(t, dmg(f("sweep_damage")), &"physical", "Crook Sweep"):
		var peat := bog().nearest_ground(m.global_position, BogRules.Ground.PEAT)
		BogController.drag(m, peat if peat != m.global_position else m.global_position + forward() * f("sweep_push"), f("sweep_push"))


func _herd() -> void:
	call_out("Old Lanthorn drives his flock! Shoot the wisps or step aside.", WispmireScenery.WISP)
	pose_tell(&"release_special")
	var way := Vector3.RIGHT if randf() < 0.5 else Vector3.LEFT
	var n := int(f("herd_wisps"))
	for i in n:
		var at := arena_center - way * f("herd_start") + Vector3(0, 0.2, ((i + 0.5) / n - 0.5) * f("herd_width"))
		var w := spawn_add(load(HERD_WISP), at) as BogEnemy
		w.course = way
		w.face_toward(at + way)


# ---------------------------------------------------------------- Snuff and False Lights

func _begin_snuff() -> void:
	call_out("Snuff! Get to a standing stone.", Color(0.6, 0.7, 0.9))
	start_cast("Snuff", f("snuff_cast"), false, _snuffed)
	pose_tell(&"windup_special", {"seconds": f("snuff_cast")})


func _snuffed() -> void:
	pose_tell(&"release_special")
	mode = Mode.SNUFFED
	_time_left = f("snuff_seconds")
	bog().sight_cap = f("snuff_sight")
	auras.apply(&"snuffed", INF)
	_spots.clear()
	var n := int(f("false_lights"))
	var turn := randf() * TAU
	for i in n:
		_spots.append(arena_center + Vector3(cos(turn + TAU * i / n), 0, sin(turn + TAU * i / n)) * f("light_ring") + Vector3(0, 0.2, 0))
	_hide_spot = _spots.pick_random()


## His footprints glow, so someone close can follow him.
func _walk_unseen(delta: float) -> void:
	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = f("footstep_interval")
		Fx.disc(get_parent(), global_position + Vector3(0, 0.05, 0), 0.7, WispmireScenery.TRUE_WISP, 1.4)
	_time_left -= delta
	if _time_left <= 0.0:
		_false_lights()


func desired_velocity() -> Vector3:
	match mode:
		Mode.SNUFFED:
			var to := _hide_spot - global_position
			to.y = 0.0
			return to.normalized() * f("snuff_speed") if to.length() > 0.5 else Vector3.ZERO
		Mode.HIDING:
			return Vector3.ZERO
	return super.desired_velocity()


## The lights come on: one is him.
func _false_lights() -> void:
	mode = Mode.HIDING
	_time_left = f("lights_seconds")
	global_position = _hide_spot
	auras.remove(&"snuffed")
	for at in _spots:
		if at == _hide_spot:
			continue
		var e := spawn_add(load(FALSE_LIGHT), at)
		e.max_health = max_health
		e.health = health
		e.damaged.connect(_on_false_hit)
		e.face_toward(arena_center)
		_falses.append(e)
	face_toward(arena_center)
	var together := party().size() >= 2 and f("leash_seconds") > 0.0
	if together:
		_begin_leash()
	else:
		bog().sight_cap = INF
	call_out("Pop every false light with an aimed ability!" if must_pop() else "Which light is he? The real one has a shadow.", WispmireScenery.TRUE_WISP)


## Three players and more: false lights left standing burst over everyone.
func must_pop() -> bool:
	return f("burst_damage") > 0.0


func _on_false_hit(e: EnemyBase, hit: HitInfo) -> void:
	if hit.amount > 0.0 and _falses.has(e):
		_falses.erase(e)
		_pop.call_deferred(e, not (must_pop() and hit.is_aimed))


func _pop(e: EnemyBase, dazzles: bool) -> void:
	if not is_instance_valid(e):
		return
	Fx.flash(get_parent(), e.center(), WispmireScenery.WISP, 8.0, 14.0, 0.4)
	Fx.burst(get_parent(), e.center(), WispmireScenery.WISP, 2.5)
	if dazzles:
		event.emit(&"false_light_hit", {})
		for m in Party.within(get_tree(), e.global_position, f("dazzle_radius")):
			m.auras.apply(&"dazzled", bog().tuning.dazzle_seconds)
	_remove(e)


func _remove(e: EnemyBase) -> void:
	if not e.is_dead:
		e.health = 0.0
		e._die()


func _on_damaged(hit: HitInfo) -> void:
	super._on_damaged(hit)
	if mode == Mode.HIDING and hit.amount > 0.0:
		_found()


func _found() -> void:
	call_out("Found him!", Color(0.7, 1.0, 0.7))
	mode = Mode.FIGHT
	if must_pop():
		# The rest of the lights keep burning down: _tick_fuse bursts them.
		timers[&"fuse"] = _time_left
	else:
		_clear_falses()


## Nobody found him in time: he steps back out.
func _lights_out() -> void:
	mode = Mode.FIGHT
	if must_pop():
		_burst_lights()
	_clear_falses()


func _burst_lights() -> void:
	for e in _falses:
		if not is_instance_valid(e) or e.is_dead:
			continue
		Fx.burst(get_parent(), e.center(), Color(1.0, 0.5, 0.3), f("burst_radius") * 0.5)
		for m in Party.within(get_tree(), e.global_position, f("burst_radius")):
			m.take_damage(dmg(f("burst_damage")), &"nature", "False Light")


func _clear_falses() -> void:
	for e in _falses:
		if is_instance_valid(e):
			_remove(e)
	_falses.clear()


# ---------------------------------------------------------------- Lantern Leash (W9)

func _begin_leash() -> void:
	_bearer = random_member()
	_leash_left = f("leash_seconds")
	_apart.clear()
	_bearer.auras.apply(&"lantern_leash", _leash_left)
	for i in lamps.size():
		_set_lamp(i, false)
	call_out("Lantern Leash! Stay close to whoever carries the light.", WispmireScenery.TRUE_WISP)


func _tick_leash(delta: float) -> void:
	if timers.has(&"fuse") and timers[&"fuse"] <= 0.0:
		timers.erase(&"fuse")
		_burst_lights()
		_clear_falses()
	if _leash_left <= 0.0:
		return
	_leash_left -= delta
	if _leash_left <= 0.0 or not is_instance_valid(_bearer) or _bearer.is_dead:
		_leash_left = 0.0
		bog().sight_cap = INF
		_relight()
		return
	for m in party():
		if m == _bearer:
			continue
		var far := _flat(m.global_position, _bearer.global_position) > f("leash_metres")
		_apart[m.peer_id] = float(_apart.get(m.peer_id, 0.0)) + delta if far else 0.0
		if _apart[m.peer_id] >= f("leash_grace"):
			_apart[m.peer_id] = 0.0
			m.auras.apply(&"dazzled", bog().tuning.dazzle_seconds)
			m.take_damage(dmg(f("leash_damage")), &"shadow", "The dark")


## Every stone that hasn't sunk shines again.
func _relight() -> void:
	for i in lamps.size():
		_set_lamp(i, i >= sunk)


# ---------------------------------------------------------------- Mire Ring

func _mire_ring() -> void:
	if not timers.has(&"mire"):
		timers[&"mire"] = 0.0
	if sunk >= lamps.size() or not every(&"mire", f("mire_ring_interval")):
		return
	_set_lamp(sunk, false)
	var depth := stone_half.size.y / lamps.size()
	var z := stone_half.end.y - depth * (sunk + 0.5)
	# A strip runs the way it faces: from the east edge, west across the stone.
	track(BogPatch.strip(get_parent(), Vector3(stone_half.end.x, 0, z), PI * 0.5, BogRules.Ground.PEAT, stone_half.size.x, depth, 0.0))
	Fx.spray(get_parent(), lamps[sunk].global_position + Vector3(0, 0.5, 0), WispmireScenery.PEAT, 40, 6.0, true)
	sunk += 1
	event.emit(&"stone_sunk", {"count": sunk})
	call_out("Mire Ring: a stone sinks! %d left." % (lamps.size() - sunk), Color(0.8, 0.65, 0.4))


func _on_reset() -> void:
	super._on_reset()
	mode = Mode.FIGHT
	sunk = 0
	_leash_left = 0.0
	_falses.clear()
