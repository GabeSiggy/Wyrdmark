class_name Brannoc
extends BossBase
## Boss 1: Brannoc the Wreck-Warden (dungeon spec). Tests positioning and using cover.
## Solo: no tethers, 2 Wreckage piles at the start. Groups: Chained Harpoon ties two players together
## (D9), and in parties of 3 or more the volley comes in two waves and a friend can cut the chain.

const CHAIN := "res://data/enemies/harpoon_chain.tres"

var water: WaterZone
var sinking: bool = false
var piles_floated: int = 0
var _start_piles: Array[Vector3] = []
## The chained pair, how long they have left, and the link a friend can break (parties of 3 or more).
var _chained: Array[Player] = []
var _chain_left: float = 0.0
var _chain_link: Enemy = null


func _ready() -> void:
	super._ready()
	var chain := HarpoonChain.new()
	chain.snap_distance = f("chain_snap_distance")
	add_child(chain)


func _make_model() -> CharacterModel:
	return BrannocModel.new().build(body_color)


func _model() -> BrannocModel:
	return model as BrannocModel


func place_start_piles(points: Array[Vector3]) -> void:
	_start_piles = points
	_spawn_start_piles()


func _spawn_start_piles() -> void:
	for p in _start_piles:
		_spawn_pile(p)


func _spawn_pile(at: Vector3) -> Wreckage:
	var w := Wreckage.new()
	get_parent().add_child(w)
	w.global_position = Vector3(at.x, arena_center.y, at.z)
	w.rotation_degrees.y = randf_range(-30, 30)
	track(w)
	return w


func _start_timers() -> void:
	timers[&"hullsmash"] = f("first_hullsmash")
	timers[&"wreck_toss"] = f("first_wreck_toss")
	timers[&"harpoon_volley"] = f("first_harpoon_volley")
	timers[&"undertow"] = f("first_undertow")
	timers[&"float"] = f("float_interval")
	timers[&"chain"] = f("first_chain")


func phase_name() -> String:
	return "Sinking Cove! Piles float away" if sinking else "The Cove's Mouth"


func _boss_tick(delta: float, p: Player) -> void:
	melee(delta, p, f("melee_damage"))
	if not sinking and health / max_health <= f("sinking_threshold"):
		sinking = true
		phase = 2
		call_out("Sinking Cove! The tide floods in and the wreckage starts to float away. Burn him!", Color(0.4, 0.7, 1.0))
		if water != null:
			water.set_level(f("sinking_water_level"), 3.0)
		timers[&"float"] = f("float_interval")
	if not _chained.is_empty():
		_tick_chain(delta)
	if is_casting():
		return
	if f("chain_interval") > 0.0 and party().size() >= 2 and every(&"chain", f("chain_interval")):
		_throw_chain()
		return
	if every(&"hullsmash", f("hullsmash_interval")):
		face_toward(aim_target(p).global_position)
		var cast := f("hullsmash_cast")
		var t := Telegraph.cone(get_parent(), global_position, forward(), f("hullsmash_range"), f("hullsmash_angle"), cast, _hullsmash_hit, data.shows_warning(&"hullsmash"))
		track(t)
		pose_tell(&"windup_hullsmash", {"seconds": cast})
		start_cast("Hullsmash", cast, false, Callable())
		return
	if every(&"wreck_toss", f("wreck_toss_interval")):
		var at := random_member().global_position
		var t := Telegraph.circle(get_parent(), at, f("wreck_toss_radius"), f("wreck_toss_delay"), _wreck_toss_hit, Color(1.0, 0.2, 0.1), data.shows_warning(&"wreck_toss"))
		track(t)
		pose_tell(&"toss_wreck", {"at": at, "seconds": f("wreck_toss_delay")})
		return
	if every(&"harpoon_volley", f("harpoon_volley_interval")):
		call_out("Brannoc readies a Harpoon Volley! Hide behind a Wreckage pile!", Color(1.0, 0.5, 0.3))
		start_cast("Harpoon Volley", f("harpoon_volley_cast"), false, _harpoon_volley)
		pose_tell(&"windup_harpoon", {"seconds": f("harpoon_volley_cast"), "target": aim_target(p)})
		return
	if every(&"undertow", f("undertow_interval")):
		call_out("Undertow! Brannoc drags you through the water.", Color(0.4, 0.7, 1.0))
		Fx.disc(get_parent(), global_position, 12.0, Fx.WATER_COLOR, 1.0)
		pose_tell(&"undertow_sweep")
		for m in party():
			var to := global_position - m.global_position
			to.y = 0
			var dist := minf(to.length() - reach, f("undertow_distance"))
			if dist > 0.5:
				m.pull_toward(m.global_position + to.normalized() * dist, f("undertow_pull_seconds"))
			m.apply_soaked(f("undertow_soak_seconds"))
		return
	if sinking and every(&"float", f("float_interval")):
		var piles := get_tree().get_nodes_in_group(&"wreckage")
		if not piles.is_empty():
			var w := piles[0] as Wreckage
			w.break_apart(true)
			piles_floated += 1
			event.emit(&"wreckage_lost", {})
			call_out("A Wreckage pile floats away!", Color(0.6, 0.8, 1.0))


func _hullsmash_hit(t: Telegraph) -> void:
	pose_tell(&"slam", {"at": global_position + forward() * 4.5})
	hit_all_in(t, dmg(f("hullsmash_damage")), &"physical", "Hullsmash")


func _wreck_toss_hit(t: Telegraph) -> void:
	Fx.burst(get_parent(), t.global_position + Vector3(0, 0.5, 0), Color(0.6, 0.45, 0.3), 4.0)
	hit_all_in(t, dmg(f("wreck_toss_damage")), &"physical", "Wreck Toss")
	_spawn_pile(t.global_position)


## Every wave needs its own cover, because a pile breaks when it takes one.
func _harpoon_volley() -> void:
	for wave in int(f("harpoon_volley_waves")):
		if wave > 0:
			await get_tree().create_timer(f("harpoon_wave_gap")).timeout
			if is_dead or not is_engaged:
				return
			call_out("Another wave of harpoons!", Color(1.0, 0.5, 0.3))
		_harpoon_wave()


func _harpoon_wave() -> void:
	var members := party()
	if members.is_empty():
		pose_tell(&"cancel")
		return
	# One harpoon at each of you (or at the pile you hide behind), the rest scattered around.
	var targets: Array[Vector3] = []
	var used: Array[Wreckage] = []
	var exposed: Array[Player] = []
	for m in members:
		var cover := _cover_of(m)
		if cover == null:
			exposed.append(m)
		elif not used.has(cover):
			used.append(cover)
		targets.append((cover.global_position if cover != null else m.global_position) + Vector3(0, 1.0, 0))
	while targets.size() < 7:
		targets.append(members[0].global_position + Vector3(randf_range(-10, 10), 0.1, randf_range(-10, 10)))
	pose_tell(&"throw_harpoons", {"targets": targets})
	for w in used:
		call_out("The Wreckage pile takes the volley and breaks.", Color(0.8, 0.9, 0.8))
		w.break_apart()
	for m in exposed:
		m.take_damage(dmg(f("harpoon_volley_damage")), &"physical", "Harpoon Volley")


func _cover_of(m: Player) -> Wreckage:
	for n in get_tree().get_nodes_in_group(&"wreckage"):
		var w := n as Wreckage
		if w.blocks(global_position, m.global_position):
			return w
	return null


# ---------------------------------------------------------------- Chained Harpoon (D9, groups only)

func _throw_chain() -> void:
	# One of you at random, and whoever is closest to them.
	var members := party()
	var first: Player = members.pick_random()
	members.sort_custom(func(a: Player, b: Player) -> bool: return _flat(a.global_position, first.global_position) < _flat(b.global_position, first.global_position))
	_chained = [first, members[1] if members[0] == first else members[0]] as Array[Player]
	_chain_left = f("chain_seconds")
	pose_tell(&"throw_harpoons", {"targets": [_chained[0].center(), _chained[1].center()]})
	for m in _chained:
		# It yanks the pair together first, so standing apart already is no free pass.
		m.pull_toward(_chain_middle(), f("chain_yank_seconds"))
		m.auras.apply(&"chained", _chain_left)
		m.tell("CHAINED! Run away from each other to snap it!", Color(1.0, 0.5, 0.3))
	var cutters := members.size() >= 3 and f("chain_can_be_cut") > 0.0
	for m in members:
		if not _chained.has(m):
			m.tell("Two friends are chained! Break the chain link between them.", Color(1.0, 0.8, 0.4))
	if cutters:
		_chain_link = spawn_add(load(CHAIN) as EnemyData, _chain_middle())
		_chain_link.died.connect(func(link: EnemyBase) -> void:
			if link.health <= 0.0:
				_end_chain("The chain is cut!"))


func _chain_middle() -> Vector3:
	return (_chained[0].global_position + _chained[1].global_position) * 0.5 + Vector3(0, 0.1, 0)


func _tick_chain(delta: float) -> void:
	for m in _chained:
		if not is_instance_valid(m) or not m.is_inside_tree() or m.is_dead:
			_end_chain("")
			return
	if _chain_link != null and is_instance_valid(_chain_link) and not _chain_link.is_dead:
		_chain_link.global_position = _chain_middle()
	var yanked := f("chain_seconds") - _chain_left > f("chain_yank_seconds") + 0.3
	if yanked and _flat(_chained[0].global_position, _chained[1].global_position) >= f("chain_snap_distance"):
		_end_chain("The chain snaps!")
		return
	_chain_left -= delta
	if _chain_left > 0.0:
		return
	var pair := _chained.duplicate()
	_end_chain("Brannoc hauls in the chain!")
	for m: Player in pair:
		var away := m.global_position - global_position
		away.y = 0.0
		m.pull_toward(global_position + away.normalized() * reach, f("chain_pull_seconds"))
		m.stun(f("chain_stun_seconds"), "Hauled in")


func _end_chain(text: String) -> void:
	for m in _chained:
		if is_instance_valid(m) and m.is_inside_tree():
			m.auras.remove(&"chained")
			Fx.burst(get_parent(), m.center(), Color(0.7, 0.72, 0.78), 1.4)
	_chained.clear()
	if _chain_link != null and is_instance_valid(_chain_link):
		_chain_link.queue_free()
	_chain_link = null
	if text != "":
		call_out(text, Color(0.8, 0.9, 1.0))


func _die() -> void:
	_end_chain("")
	super._die()


func _on_reset() -> void:
	_end_chain("")
	sinking = false
	piles_floated = 0
	if water != null:
		water.set_level(f("water_level"), 1.0)
	_spawn_start_piles()
