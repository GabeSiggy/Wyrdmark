class_name Fiachra
extends BogBoss
## Boss 2 of Wispmire Hollow: Fiachra the Peat King (Wispmire spec, W10 and W11). He marks players with
## three curses at once, each cleared its own way (HollowSpells checks that on the player's machine).
## The fight's choice: hold him on peat, where he hits softer, or on the stone stair, where lightning
## chains again and he takes more damage. Numbers: data/dungeons/wispmire/bosses/fiachra.tres.

const THRALL := "res://data/enemies/peat_thrall.tres"
const TURF_CUTTER := "res://data/enemies/turf_cutter.tres"
const CORD := "res://data/enemies/bog_cord.tres"

## The stone stair at the arena's edge, as x and z.
var stair: Rect2 = Rect2()
var pool_center: Vector3
var casts: int = 0
## Cord enemy -> the member it strangles.
var _cords: Dictionary = {}
var _rises: int = 0
var _spreading: bool = false


func _init() -> void:
	leaves_behind = [&"dazzled", Threefold.CORD, Threefold.BLOW, Threefold.DROWNING]


func phase_name() -> String:
	if on_stair():
		return "On the stone stair: he takes more damage and hits harder"
	return "Threefold Death in %ds" % int(ceil(maxf(timers.get(&"threefold", 0.0), 0.0)))


func _start_timers() -> void:
	timers[&"slam"] = f("first_slam")
	timers[&"torc"] = f("first_torc")
	timers[&"threefold"] = f("first_threefold")


## W11: on stone he isn't Grounded, takes more damage and slams harder.
func on_stair() -> bool:
	var b := bog()
	return b != null and stair.has_point(Vector2(global_position.x, global_position.z)) and not b.is_grounded(global_position)


func incoming_damage_multiplier(hit: HitInfo) -> float:
	return super.incoming_damage_multiplier(hit) * (1.0 + f("stair_damage_taken") if on_stair() else 1.0)


func slam_damage() -> float:
	return dmg(f("slam_damage")) * (1.0 + f("stair_slam_bonus") if on_stair() else 1.0)


func _boss_tick(delta: float, p: Player) -> void:
	_hold_cords()
	var share := health / max_health
	var rises := [f("rise_first"), f("rise_second")]
	if _rises < rises.size() and share <= rises[_rises]:
		_rises += 1
		_bog_rise()
	if not _spreading and share <= f("burial_threshold"):
		_spreading = true
		_burial_pool()
	melee(delta, p, f("swing_damage"), f("swing_interval"))
	if is_casting():
		return
	if every(&"threefold", f("threefold_interval")):
		start_cast("Threefold Death", f("threefold_cast"), false, _threefold)
		pose_tell(&"windup_special", {"seconds": f("threefold_cast")})
	elif every(&"torc", f("torc_interval")):
		_throw_torc(random_member())
	elif every(&"slam", f("slam_interval")):
		_warn(Telegraph.circle(get_parent(), aim_target(p).global_position, f("slam_radius"), f("slam_cast"), _slam_done, DANGER, data.shows_warning(&"turf_slam")), "Turf Slam", f("slam_cast"))


# ---------------------------------------------------------------- Turf Slam and Torc Throw

func _slam_done(t: Telegraph) -> void:
	pose_tell(&"release_special")
	Fx.spray(get_parent(), t.global_position + Vector3(0, 0.4, 0), WispmireScenery.PEAT, 40, 8.0, true)
	hit_all_in(t, slam_damage(), &"physical", "Turf Slam")
	# The ground turns to peat, but he can't bury the stair.
	if not stair.has_point(Vector2(t.global_position.x, t.global_position.z)) and bog().ground_at(t.global_position) == BogRules.Ground.STONE:
		track(BogPatch.circle(get_parent(), t.global_position, BogRules.Ground.PEAT, f("slam_radius"), f("slam_peat_seconds")))


func _throw_torc(at: Player) -> void:
	if at == null:
		return
	_warn(Telegraph.line(get_parent(), global_position, at.global_position - global_position, f("torc_length"), f("torc_width"), f("torc_cast"), _torc_out, DANGER, data.shows_warning(&"torc_throw")), "Torc Throw", f("torc_cast"))


## Out along the line, then back along the same line. The way back starts as soon as it lands.
func _torc_out(t: Telegraph) -> void:
	pose_tell(&"release_special")
	var far := t.global_position - t.global_basis.z * f("torc_length")
	Fx.hurl(get_parent(), &"stone", t.global_position + Vector3(0, 1.2, 0), far + Vector3(0, 1.2, 0), Color(0.95, 0.75, 0.3), 0.35, 0.8)
	hit_all_in(t, dmg(f("torc_damage")), &"physical", "Torc Throw")
	track(Telegraph.line(get_parent(), far, t.global_basis.z, f("torc_length"), f("torc_width"), f("torc_return"), _torc_back, DANGER, data.shows_warning(&"torc_return")))


func _torc_back(t: Telegraph) -> void:
	Fx.hurl(get_parent(), &"stone", t.global_position + Vector3(0, 1.2, 0), t.global_position - t.global_basis.z * f("torc_length") + Vector3(0, 1.2, 0), Color(0.95, 0.75, 0.3), 0.35, 0.8)
	hit_all_in(t, dmg(f("torc_damage")), &"physical", "Torc Throw")


# ---------------------------------------------------------------- Threefold Death (W10)

func _threefold() -> void:
	pose_tell(&"release_special")
	var alive := party()
	var order: Array[int] = []
	for i in alive.size():
		order.append(i)
	order.shuffle()
	var lists := Threefold.assign(casts, Game.mark >= 1, order)
	casts += 1
	for i in alive.size():
		for curse: StringName in lists[i]:
			_curse(alive[i], curse)
	call_out("Threefold Death! Clear every curse on you before it kills.", Color(0.85, 0.7, 0.4))


func _curse(m: Player, curse: StringName) -> void:
	var seconds := f("curse_seconds")
	m.auras.apply(curse, seconds, dmg(f("curse_damage")))
	match curse:
		Threefold.CORD:
			m.tell("CORD: dash to snap it!" if Threefold.dash_breaks_cord(Game.party_size) else "CORD: your friends must cut it!", Color(1.0, 0.8, 0.5))
			if party().size() >= 2:
				var cord := spawn_add(load(CORD), m.global_position + Vector3(0, 2.2, 0))
				cord.set_physics_process(false)
				cord.died.connect(_on_cord_cut)
				_cords[cord] = m
		Threefold.DROWNING:
			track(BogPatch.circle(get_parent(), m.global_position, BogRules.Ground.POOL, f("drown_radius"), seconds, m.peer_id))


## Cords stay round their victim's neck, and go when the curse does.
func _hold_cords() -> void:
	for cord: Variant in _cords.keys():
		if not is_instance_valid(cord) or (cord as EnemyBase).is_dead:
			_cords.erase(cord)
			continue
		var m: Player = _cords[cord]
		if not is_instance_valid(m) or m.is_dead or not m.auras.has(Threefold.CORD):
			_cords.erase(cord)
			(cord as Node).queue_free()
			continue
		(cord as Node3D).global_position = m.global_position + Vector3(0, 2.2, 0)


func _on_cord_cut(cord: EnemyBase) -> void:
	var m := _cords.get(cord) as Player
	if m == null or not is_instance_valid(m) or not is_engaged:
		return
	m.auras.remove(Threefold.CORD)
	m.tell("The cord is cut!", Color(0.6, 1.0, 0.6))


# ---------------------------------------------------------------- Bog Rise and Burial Pool

func _bog_rise() -> void:
	call_out("The bog dead rise from the pool!", Color(0.8, 0.65, 0.4))
	var thralls := int(f("rise_thralls"))
	var cutters := int(f("rise_cutters"))
	for i in thralls + cutters:
		var a := TAU * i / (thralls + cutters)
		var at := pool_center + Vector3(cos(a) * 4.0, 0.2, sin(a) * 4.0)
		Fx.spray(get_parent(), at, WispmireScenery.PEAT, 24, 6.0, true)
		spawn_add(load(THRALL if i < thralls else TURF_CUTTER), at)


## His pool spreads over most of the arena. Only the stair stays dry.
func _burial_pool() -> void:
	call_out("The burial pool spreads! Drag him to the stone stair.", Color(0.5, 0.8, 0.7))
	for i in int(f("burial_pools")):
		var a := TAU * i / f("burial_pools")
		var at := pool_center + Vector3(cos(a) * f("burial_reach"), 0, sin(a) * f("burial_reach"))
		if not stair.grow(f("burial_radius") * 0.8).has_point(Vector2(at.x, at.z)):
			track(BogPatch.circle(get_parent(), at, BogRules.Ground.POOL, f("burial_radius"), 0.0))


func _on_reset() -> void:
	super._on_reset()
	casts = 0
	_rises = 0
	_spreading = false
	_cords.clear()
