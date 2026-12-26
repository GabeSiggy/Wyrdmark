class_name Siofra
extends BogBoss
## Boss 3 of Wispmire Hollow: Síofra, Queen of the Hollow (Wispmire spec, W12 to W15).
## Phase 1: glamoured copies, stolen names, Thornknights. Phase 2: the court goes dark, players carry
## wisp lanterns, and Changelings wear the players' shapes. Phase 3: the hill breaks open, all fog goes,
## and her Name Bursts have to be interrupted. All along she offers bargains (HollowSpells answers them).
## Numbers: data/dungeons/wispmire/bosses/siofra.tres.

const COPY := "res://data/enemies/siofra_copy.tres"
const THORNKNIGHT := "res://data/enemies/thornknight.tres"
const TWIN := "res://data/enemies/changeling_twin.tres"
const NAME_BURST := "Name Burst"

var waves: int = 0
var _thorn_court: bool = false
var _lanterns: Array[WispLantern] = []
## Members who carried a lantern a moment ago: where it burns out, peat spreads.
var _lit: Dictionary = {}
## Name Bursts still to stop in this set, and when the next one starts.
var _bursts_left: int = 0
var _burst_gap: float = 0.0
var _phase_three_time: float = 0.0
var _bargain_broken: bool = false


func _init() -> void:
	leaves_behind = [&"dazzled", &"name_stolen", &"bargain_offer", &"fair_bargain", &"bargain_lock_a", &"bargain_lock_b", &"wisp_lantern"]


func phase_name() -> String:
	match phase:
		2:
			return "Under the Hill: carry the lanterns"
		3:
			return "Broken Bargain!" if _bargain_broken else "The Mound Breaks: interrupt Name Burst"
	return "The Court"


func _start_timers() -> void:
	timers[&"lash"] = f("lash_interval")
	timers[&"glamour_step"] = f("first_glamour_step")
	timers[&"bargain"] = f("first_bargain")
	timers[&"name_thief"] = f("first_name_thief")


func _boss_tick(delta: float, p: Player) -> void:
	var foe := aim_target(p)
	if not is_casting():
		face_toward(foe.global_position)
	var share := health / max_health
	if phase == 1 and share <= f("phase2_threshold"):
		_under_the_hill()
	if phase == 2 and share <= f("phase3_threshold"):
		_mound_breaks()
	if not _thorn_court and share <= f("thorn_court_threshold"):
		_thorn_court = true
		_call_thorn_court()
	_offer_bargains()
	match phase:
		2:
			_tick_dark()
		3:
			_tick_bursts(delta)
	if is_casting():
		return
	if every(&"lash", f("lash_interval")):
		_thorn_lash(foe)
	if phase < 3 and every(&"glamour_step", f("glamour_step_interval")):
		_glamour_step()
	elif phase < 3 and f("name_thief_interval") > 0.0 and every(&"name_thief", f("name_thief_interval")):
		_steal_name()


func _thorn_lash(foe: Player) -> void:
	pose_tell(&"melee_swing")
	Fx.streak(get_parent(), center(), foe.center(), WispmireScenery.FAE, 0.14, 0.25)
	foe.take_damage(dmg(f("lash_damage")), &"nature", "Thorn Lash")


# ---------------------------------------------------------------- phase 1, The Court

## She blinks away and leaves a copy that only pretends to cast.
func _glamour_step() -> void:
	pose_tell(&"release_special")
	var old := global_position
	var a := randf() * TAU
	var at := arena_center + Vector3(cos(a), 0, sin(a)) * randf_range(f("step_near"), f("step_far")) + Vector3(0, 0.2, 0)
	Fx.burst(get_parent(), center(), WispmireScenery.FAE, 2.4)
	# Out of sight for a blink, so a locked target lets go and the copy can fool you.
	auras.apply(&"snuffed", f("step_unseen_seconds"))
	global_position = at
	Fx.burst(get_parent(), center(), WispmireScenery.FAE, 2.4)
	var copy := spawn_add(load(COPY), old)
	copy.max_health = max_health
	copy.health = health
	copy.face_toward(player().global_position)
	_pretend(copy)


## A made-up spell on the copy's cast bar, until it fades.
func _pretend(copy: Enemy) -> void:
	while is_instance_valid(copy) and not copy.is_dead and is_engaged:
		copy.start_cast(["Thorn Lash", NAME_BURST, "Glamour Step"].pick_random(), f("fake_cast"), true, Callable())
		copy.pose_tell(&"windup_special", {"seconds": f("fake_cast")})
		await get_tree().create_timer(f("fake_cast") + 0.6).timeout


## Friends can't aim heals at someone without a name. The healing code skips them for a while.
func _steal_name() -> void:
	var m := random_member()
	if m == null or party().size() < 2:
		return
	m.auras.apply(&"name_stolen", f("name_stolen_seconds"))
	Fx.streak(get_parent(), m.center(), center(), WispmireScenery.TRUE_WISP, 0.2, 0.5)
	call_out("Síofra steals a name! Heals can't find them, only aimed or area healing.", WispmireScenery.FAE)


func _call_thorn_court() -> void:
	call_out("Thornknights! They throw back damage from far away.", WispmireScenery.MOSS.lightened(0.4))
	var n := int(f("thorn_knights"))
	for i in n:
		spawn_add(load(THORNKNIGHT), arena_center + Vector3((i - (n - 1) * 0.5) * 10.0, 0.2, -8))


# ---------------------------------------------------------------- Fair Bargain (W12)

func _offer_bargains() -> void:
	if not every(&"bargain", f("broken_interval") if _bargain_broken else f("bargain_interval")):
		return
	call_out("Broken Bargain! She takes two abilities." if _bargain_broken else "Síofra offers a bargain...", WispmireScenery.FAE)
	for m in party():
		# 1 = you may refuse. 2 = no choice, and it costs two abilities.
		m.auras.apply(&"bargain_offer", f("bargain_offer_seconds"), 2.0 if _bargain_broken else 1.0)


# ---------------------------------------------------------------- phase 2, Under the Hill

func _under_the_hill() -> void:
	phase = 2
	cancel_cast()
	call_out("The court sinks into the dark! Pick up a wisp lantern.", Color(0.5, 0.5, 0.8))
	_all_lamps(false)
	bog().sight_cap = f("dark_sight")
	timers[&"twins"] = f("first_twins")
	timers[&"lantern"] = 0.0


## Somewhere in the court you have to walk to: never right on top of a player.
func _lantern_spot() -> Vector3:
	var best := arena_center
	var best_gap := -1.0
	for i in 12:
		var a := randf() * TAU
		var spot := arena_center + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, f("step_far"))
		var gap := INF
		for m in party():
			gap = minf(gap, Vector2(m.global_position.x - spot.x, m.global_position.z - spot.z).length())
		if gap >= f("lantern_min_gap"):
			return spot
		if gap > best_gap:
			best = spot
			best_gap = gap
	return best


func _tick_dark() -> void:
	if every(&"lantern", f("lantern_interval")):
		_lanterns = _lanterns.filter(func(l: Variant) -> bool: return is_instance_valid(l) and not (l as Node).is_queued_for_deletion())
		if _lanterns.size() < int(f("lanterns_max")):
			var l := WispLantern.new()
			l.seconds = bog().tuning.lantern_seconds
			l.position = _lantern_spot()
			get_parent().add_child(l)
			_lanterns.append(l)
			track(l)
	for m in party():
		var lit := m.auras.has(&"wisp_lantern")
		if _lit.get(m.peer_id, false) and not lit:
			track(BogPatch.circle(get_parent(), m.global_position, BogRules.Ground.PEAT, f("lantern_peat_radius"), f("lantern_peat_seconds")))
		_lit[m.peer_id] = lit
	if every(&"twins", f("twins_interval")):
		_spawn_twins()


## One Changeling for each player, wearing that player's shape (W13). Two players fight each other's.
func _spawn_twins() -> void:
	waves += 1
	call_out("Changelings step out of the fog, wearing your faces!", WispmireScenery.FAE)
	var alive := party()
	var n := alive.size()
	for i in n:
		_spawn_twin(alive[i], alive[(i + 1) % n] if n == 2 else alive[i], TAU * i / n)
	if f("tank_twin") > 0.0 and waves % 2 == 0:
		for m in alive:
			if ClassData.of(m.party_class_id()).role_id() == &"tank":
				_spawn_twin(m, m, PI / n)
				break


func _spawn_twin(who: Player, foe: Player, angle: float) -> void:
	var c := spawn_add(load(TWIN), arena_center + Vector3(cos(angle), 0, sin(angle)) * f("step_far") + Vector3(0, 0.2, 0)) as Changeling
	c.become_twin_of(who, Net.bar_of(who))
	c.threat.add(foe, f("twin_threat"))


# ---------------------------------------------------------------- phase 3, The Mound Breaks (W14)

func _mound_breaks() -> void:
	phase = 3
	cancel_cast()
	_phase_three_time = Game.time
	call_out("The hill cracks open! Moonlight floods in.", Color(0.85, 0.9, 1.0))
	Fx.flash(get_parent(), arena_center + Vector3(0, 6, 0), Color(0.8, 0.85, 1.0), 12.0, 40.0, 1.2)
	_all_lamps(true)
	bog().sight_cap = INF
	bog().fog_lifted = true
	bog().all_stone = true
	for l in _lanterns:
		if is_instance_valid(l):
			l.queue_free()
	_lanterns.clear()
	timers[&"burst"] = f("first_burst")


func _tick_bursts(delta: float) -> void:
	if not _bargain_broken and Game.time - _phase_three_time >= f("broken_bargain_after"):
		_bargain_broken = true
		timers[&"bargain"] = 0.0
	if is_casting():
		return
	if _bursts_left > 0:
		_burst_gap -= delta
		if _burst_gap <= 0.0:
			_cast_burst()
	elif every(&"burst", f("burst_interval")):
		_bursts_left = int(f("bursts_in_a_row"))
		_cast_burst()


## Solo it is a circle you can walk out of. In a group only an interrupt stops it.
func _cast_burst() -> void:
	var seconds := f("name_burst_cast")
	if f("burst_radius") > 0.0:
		track(Telegraph.circle(get_parent(), global_position, f("burst_radius"), seconds, _burst_lands, DANGER, data.shows_warning(&"name_burst")))
		start_cast(NAME_BURST, seconds, true, Callable())
	else:
		start_cast(NAME_BURST, seconds, true, _burst_all)
	pose_tell(&"windup_special", {"seconds": seconds})


func _burst_lands(t: Telegraph) -> void:
	_bursts_left = 0
	pose_tell(&"release_special")
	Fx.burst(get_parent(), center(), WispmireScenery.TRUE_WISP, f("burst_radius") * 0.6)
	hit_all_in(t, dmg(f("burst_damage")), &"nature", NAME_BURST)


func _burst_all() -> void:
	_bursts_left = 0
	pose_tell(&"release_special")
	Fx.burst(get_parent(), center(), WispmireScenery.TRUE_WISP, 8.0)
	for m in party():
		m.take_damage(dmg(f("burst_damage")), &"nature", NAME_BURST)


func interrupt() -> bool:
	var burst := cast_name == NAME_BURST
	var stopped := super.interrupt()
	if stopped and burst and not is_puppet():
		_bursts_left = maxi(_bursts_left - 1, 0)
		_burst_gap = f("burst_gap")
		for n in _spawned:
			if is_instance_valid(n) and n is Telegraph:
				(n as Telegraph).cancel()
		if model != null:
			model.cancel_tells()
		if _bursts_left > 0:
			call_out("Again! Someone else interrupt!", Color(1.0, 0.7, 0.5))
	return stopped


# ---------------------------------------------------------------- the end

func _die() -> void:
	super._die()
	# The fog drains out of the mound for good, on every machine.
	if bog() != null:
		bog().fog_lifted = true
	Game.announce("Síofra: \"Take them, then. They were never mine.\"", WispmireScenery.FAE)


func _on_reset() -> void:
	super._on_reset()
	waves = 0
	_thorn_court = false
	_bargain_broken = false
	_bursts_left = 0
	_lanterns.clear()
	_lit.clear()
