class_name Oran
extends BossBase
## Oran the Tollman (specs/salt-court/new-bosses.md). Townsfolk walk through his yard. Every one you hurt
## puts a weight on his scales: he hits harder, and his next bell turns more of them on you.
## The yard itself (scales, plate, paths) is OranRoom. It draws what this script decides.

const LOOK := preload("res://data/enemies/oran_stand_in.tres")
const COLLECTOR := preload("res://data/enemies/toll_collector.tres")
const BAILIFF := preload("res://data/enemies/toll_bailiff.tres")
## On him while townsfolk stand between you and him.
const GUARDED := &"guarded"
const GOLD := Color(1.0, 0.75, 0.3)

var room: OranRoom
var folk: Array[Townsfolk] = []
## On the scales. Each one makes him hit harder until the end.
var weights: int = 0
## Which of the yard's paths have a collector on them.
var walks: Array[int] = []
## Seconds left to pay, and who has to.
var toll_left: float = 0.0
var _debtor: Player = null
## Who was hurt since the last bell. Each counts once.
var _hurt: Dictionary[Townsfolk, bool] = {}
var _hurt_since_bell: int = 0
var _hurt_ever: bool = false


func _make_model() -> CharacterModel:
	var art := ArtSlot.model("oran", body_color)
	return art if art != null else RealTrashModel.new().build(LOOK)


## Called by the room, for each of the yard's townsfolk.
func watch(who: Townsfolk) -> void:
	folk.append(who)
	who.down_seconds = f("down_seconds")
	who.hurt.connect(_on_folk_hurt)
	who.went_down.connect(_on_folk_down)


func net_info() -> Dictionary:
	return super.net_info().merged({"weights": weights, "walks": walks.duplicate(), "toll": ceili(toll_left)})


func apply_net_info(info: Dictionary) -> void:
	super.apply_net_info(info)
	weights = info["weights"]
	walks.assign(info["walks"])
	toll_left = info["toll"]


func phase_name() -> String:
	return "Scales: empty" if weights == 0 else "Scales: %d weight%s, he hits %d%% harder" % [weights, "" if weights == 1 else "s", int(round(_heavier() * 100.0))]


func dmg(amount: float) -> float:
	return super.dmg(amount) * (1.0 + _heavier())


## How much harder the weights make him hit. It stops rising at weight_most, so one careless minute doesn't lose the fight.
func _heavier() -> float:
	return minf(weights, f("weight_most")) * f("weight_damage")


# ---------------------------------------------------------------- the scales

func _on_folk_hurt(who: Townsfolk) -> void:
	if not is_engaged or is_dead or _hurt.has(who):
		return
	_hurt[who] = true
	_townsperson_harmed("You hurt one of the townsfolk. A weight drops on the scales!")


## Beating someone to their knees counts once more than hurting them.
func _on_folk_down(_who: Townsfolk) -> void:
	if is_engaged and not is_dead:
		_townsperson_harmed("One of the townsfolk goes down. Another weight!")


func _townsperson_harmed(text: String) -> void:
	_hurt_since_bell += 1
	_hurt_ever = true
	_add_weight(text)


func _add_weight(text: String) -> void:
	weights += 1
	call_out(text, Color(1.0, 0.6, 0.3))
	Fx.sound(get_parent(), "hit_physical", global_position)


# ---------------------------------------------------------------- the fight

func _start_timers() -> void:
	for id: StringName in [&"slam", &"bell", &"walk", &"toll", &"guard"]:
		timers[id] = data.roll("first_" + id, Game.party_size)


func _due(id: StringName) -> bool:
	if timers[id] > 0.0:
		return false
	timers[id] = data.roll(id + "_gap", Game.party_size)
	return true


func _boss_tick(delta: float, p: Player) -> void:
	_tick_toll(delta)
	if is_casting():
		return
	if _due(&"bell"):
		pose_tell(&"windup_special", {"clip": "all_debts_due", "seconds": f("bell_cast")})
		start_cast("All Debts Due", f("bell_cast"), false, _ring_bell)
		return
	if _due(&"slam"):
		_ledger_slam(p)
		return
	if _due(&"walk"):
		_send_collector()
	if _debtor == null and _due(&"toll"):
		_ask_toll()
	if _due(&"guard"):
		_call_guards()
	if not is_guarded():
		melee(delta, p, f("melee_damage"), f("melee_interval"))


func is_guarded() -> bool:
	return auras.has(GUARDED)


## While they stand in front of him he keeps still, so you can walk round behind him.
func _wants_to_move() -> bool:
	return not is_guarded()


func _ledger_slam(p: Player) -> void:
	if not is_guarded():
		face_toward(aim_target(p).global_position)
	var cast := f("slam_cast")
	track(Telegraph.cone(get_parent(), global_position, forward(), f("slam_range"), f("slam_angle"), cast, _slam_hit, data.shows_warning(&"slam")))
	pose_tell(&"windup_special", {"clip": "ledger_slam", "seconds": cast})
	start_cast("Ledger Slam", cast, false, Callable())


func _slam_hit(t: Telegraph) -> void:
	pose_tell(&"release_special", {"clip": "ledger_slam"})
	hit_all_in(t, dmg(f("slam_damage")), &"physical", "Ledger Slam")


## All Debts Due: some always turn, and one more for each you hurt since the last bell.
func _ring_bell() -> void:
	pose_tell(&"release_special", {"clip": "all_debts_due"})
	Fx.sound(get_parent(), "hit_lightning", global_position)
	if not ArtSlot.effect(get_parent(), "bell_toll", global_position, global_rotation.y):
		Fx.ring(get_parent(), global_position + Vector3(0, 0.3, 0), GOLD, 22.0, 1.0)
	var free: Array[Townsfolk] = folk.filter(func(t: Townsfolk) -> bool: return not t.is_down() and not t.is_turned())
	free.shuffle()
	# Those who stand in front of him are asked last.
	free.sort_custom(func(a: Townsfolk, b: Townsfolk) -> bool: return a.post == Vector3.INF and b.post != Vector3.INF)
	var count := how_many_turn(_hurt_since_bell)
	for t: Townsfolk in free.slice(0, count):
		t.turn(f("turned_seconds"))
		var who := random_member()
		if who != null:
			t.threat.touch(who, 1.0)
	call_out("All debts due! %d townsfolk turn on you. Stop them, don't hurt them." % mini(count, free.size()), Color(1.0, 0.55, 0.2))
	_hurt.clear()
	_hurt_since_bell = 0


func how_many_turn(harmed: int) -> int:
	return mini(int(f("turned_least")) + harmed, int(folk.size() * f("turned_most_share")))


# ---------------------------------------------------------------- The Collector's Walk

func _send_collector() -> void:
	var free: Array[int] = []
	for i in room.paths.size():
		if not walks.has(i):
			free.append(i)
	if free.is_empty():
		return
	var i: int = free.pick_random()
	walks.append(i)
	var c := spawn_add(COLLECTOR, room.to_global(room.paths[i][0])) as Collector
	c.goal = room.to_global(room.paths[i][1])
	c.arrived.connect(func(_who: Collector) -> void: _add_weight("The collector reaches the scales. Another weight!"))
	c.died.connect(func(_who: EnemyBase) -> void: walks.erase(i))
	call_out("A collector carries a weight to the scales. Stop him!", GOLD)


# ---------------------------------------------------------------- Pay the Toll

func _ask_toll() -> void:
	_debtor = random_member()
	if _debtor == null:
		return
	toll_left = f("toll_seconds")
	_debtor.tell("Pay the toll! Stand on the glowing plate and lose a quarter of your health, or a bailiff comes for you.", GOLD)


func _tick_toll(delta: float) -> void:
	if _debtor == null:
		return
	if not is_instance_valid(_debtor) or _debtor.is_dead:
		_end_toll()
		return
	toll_left -= delta
	# A moment to read it first, so standing there by chance costs nothing.
	var on_plate := _flat(_debtor.global_position, room.to_global(room.plate)) <= f("plate_radius")
	if on_plate and toll_left < f("toll_seconds") - 1.0:
		_debtor.lose_health(_debtor.health * f("toll_share"), "The toll")
		_debtor.tell("Paid.", Color(0.7, 1.0, 0.7))
		_end_toll()
	elif toll_left <= 0.0:
		var e := spawn_add(BAILIFF, room.to_global(room.paths.pick_random()[0]))
		e.taunt_by(_debtor, 12.0)
		_debtor.tell("You didn't pay. A bailiff is after you!", Color(1.0, 0.45, 0.3))
		_end_toll()


func _end_toll() -> void:
	_debtor = null
	toll_left = 0.0


# ---------------------------------------------------------------- Stand Between

func _call_guards() -> void:
	var near: Array[Townsfolk] = folk.filter(func(t: Townsfolk) -> bool: return not t.is_down() and not t.is_turned())
	near.sort_custom(func(a: Townsfolk, b: Townsfolk) -> bool: return _flat(a.global_position, global_position) < _flat(b.global_position, global_position))
	near.resize(mini(near.size(), int(f("guard_count"))))
	for i in near.size():
		var turn := deg_to_rad((i - (near.size() - 1) * 0.5) * 35.0)
		near[i].post = global_position + forward().rotated(Vector3.UP, turn) * f("guard_distance")
	auras.apply(GUARDED, f("guard_seconds"))
	call_out("Townsfolk step in front of Oran. Get behind him!", Color(0.6, 0.85, 1.0))


## They have to be there: push or root them away and he is open again.
func _guards_in_place() -> bool:
	return folk.any(func(t: Townsfolk) -> bool: return t.post != Vector3.INF and _flat(t.global_position, t.post) < 1.5)


func incoming_damage_multiplier(hit: HitInfo) -> float:
	var m := super.incoming_damage_multiplier(hit)
	var from := hit.source as Node3D
	if is_guarded() and from != null and ShieldMath.is_in_front(forward(), from.global_position - global_position) and (is_puppet() or _guards_in_place()):
		m *= f("guard_damage_taken")
	return m


func _process(delta: float) -> void:
	super._process(delta)
	if not is_puppet() and not is_guarded():
		_dismiss_guards()


func _dismiss_guards() -> void:
	for t in folk:
		t.post = Vector3.INF


# ---------------------------------------------------------------- the end

func _cleanup() -> void:
	super._cleanup()
	_end_toll()
	walks.clear()


func _die() -> void:
	if not _hurt_ever:
		event.emit(&"exact_change", {})
		call_out("Exact Change! Nobody in the yard was hurt.", Color(1.0, 0.85, 0.3))
	for t in folk:
		t.calm()
	_dismiss_guards()
	super._die()


func _on_reset() -> void:
	weights = 0
	_hurt.clear()
	_hurt_since_bell = 0
	_hurt_ever = false
	for t in folk:
		t.reset_enemy()
