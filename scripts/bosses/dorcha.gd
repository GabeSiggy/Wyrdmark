class_name Dorcha
extends BogBoss
## Dorcha, the Black Mare (specs/wispmire-hollow/dorcha.md DM1 to DM12). Her mane catches you and she
## gallops off with you. She runs where you look, so you can steer her into a standing stone.
## Numbers: data/dungeons/wispmire/bosses/dorcha.tres. One player for now.

const DATA := preload("res://data/dungeons/wispmire/bosses/dorcha.tres")
const WATER_COLOR := Color(0.3, 0.42, 0.42)
## Inside the seat, so your eyes end up just above her neck.
const SEAT := 1.55
## So far in front of her middle is her chest.
const CHEST := 2.6
enum Doing { FIGHT, RUN, REST, HIDDEN, COMING, DAZED, RIDE }

var stones: Array[MareStone] = []
## The level says how high the ground is. Without it the room is flat.
var ground: Callable
var doing: Doing = Doing.FIGHT
## Seconds left of what she is doing.
var left: float = 0.0
var rider: Player
var rides: int = 0
var stuns: int = 0
var dives: int = 0
## For test players, who have no keys.
var pulls_back: bool = false
var _hooves_in: float = 1.5
var _behind: float = 0.0
var _run_from: Vector3
var _run_to: Vector3
var _run_speed: float = 0.0
var _hit: Array[Player] = []
var _aim: Vector3
var _locked: bool = false
var _splash_in: float = 0.0
var _around: float = 0.0
var _runs_left: int = 0
var _pace: float = 0.0
var _reined: float = 0.0
var _in_deep: float = 0.0
var _deep: MeshInstance3D


static func place(level: Node, at: Vector3, p_ground: Callable = Callable()) -> Dorcha:
	var b := Dorcha.new()
	b.setup(DATA)
	b.ground = p_ground
	b.position = at
	b.arena_center = at
	b.arena_radius = b.f("arena")
	b.ring_seal = b.f("arena")
	level.add_child(b)
	for i in int(b.f("stones")):
		var a := TAU * (i + 0.5) / b.f("stones")
		b.stones.append(MareStone.put(level, b._height(at + Vector3(sin(a), 0, cos(a)) * b.f("stones_out")), i))
	return b


func _make_model() -> CharacterModel:
	return MareModel.new().build()


func phase_name() -> String:
	match phase:
		1:
			return "The chase"
		2:
			return "The fog"
	return "The deep"


func status_text() -> String:
	var told := super.status_text() + "   Stones left: %d" % standing().size()
	match doing:
		Doing.RIDE:
			told += "   She runs where you look. Walk back to rein her in"
		Doing.HIDDEN, Doing.COMING:
			told += "   Listen"
		Doing.DAZED:
			told += "   Stunned! Hit her now"
	return told


func standing() -> Array[MareStone]:
	return stones.filter(func(s: MareStone) -> bool: return s.standing)


func _height(at: Vector3) -> Vector3:
	at.y = ground.call(at.x, at.z) if ground.is_valid() else arena_center.y
	return at


func _start_timers() -> void:
	timers[&"run"] = roll("first_run")
	timers[&"mane"] = roll("first_mane")
	pose_tell(&"scream")
	get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
		if is_instance_valid(self) and not is_dead:
			pose_tell(&"stop"))
	doing = Doing.FIGHT


func _turn(to: Vector3, delta: float) -> void:
	var way := to - global_position
	if Vector2(way.x, way.z).length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), deg_to_rad(f("turn_degrees")) * delta)


func _off(to: Vector3) -> float:
	return rad_to_deg(absf(angle_difference(rotation.y, atan2(-(to.x - global_position.x), -(to.z - global_position.z)))))


func _process(delta: float) -> void:
	# Before anything else, so a death on her back never leaves someone held there.
	if rider != null and (not is_instance_valid(rider) or rider.is_dead):
		_let_rider_go(Vector3.ZERO)
		if doing == Doing.RIDE:
			_rest(1.0)
	super._process(delta)


func _boss_tick(delta: float, p: Player) -> void:
	_drown(delta)
	_next_phase()
	left -= delta
	match doing:
		Doing.RIDE:
			_gallop(delta)
		Doing.RUN:
			_running(delta)
		Doing.REST:
			if left <= 0.0:
				_carry_on()
		Doing.DAZED:
			# In the last part the outer water is too deep to follow her into.
			if phase == 3 and _flat(global_position, arena_center) > f("deep_from") - 4.0:
				global_position = _height(global_position.move_toward(arena_center, 16.0 * delta))
			if left <= 0.0:
				pose_tell(&"awake")
				_carry_on()
		Doing.HIDDEN:
			_stalk(delta)
		Doing.COMING:
			_come(delta, p)
		Doing.FIGHT:
			_stand_and_fight(delta, p)
	# She never leaves the ground. Without this, someone squeezed under her could lift her.
	global_position.y = _height(global_position).y
	velocity.y = 0.0


func _next_phase() -> void:
	# Never in the middle of something, so nothing is cut short.
	if is_casting() or doing != Doing.FIGHT:
		return
	if phase < 3 and health <= max_health * f("phase_three"):
		phase = 3
		if bog() != null:
			bog().sight_cap = INF
		_open_deep()
		timers[&"run"] = roll("first_run")
		timers[&"mane"] = minf(timers[&"mane"], roll("first_mane"))
		call_out("The outer water drops away. Stay in the middle!", Color(0.55, 0.85, 1.0))
	elif phase == 1 and health <= max_health * f("phase_two"):
		phase = 2
		if bog() != null:
			bog().sight_cap = f("fog_sight")
		call_out("She is gone in the fog. Listen for her hooves, and stand behind a stone.", Color(0.75, 1.0, 0.85))
		_hide_away()


func _carry_on() -> void:
	pose_tell(&"stop")
	if phase == 2 and _runs_left > 0:
		_slip_off()
		return
	doing = Doing.FIGHT
	_hooves_in = maxf(_hooves_in, 0.6)
	if phase == 2:
		left = roll("fight_seconds")


func _rest(seconds: float) -> void:
	doing = Doing.REST
	left = seconds
	collision_mask = LAYER_WORLD | LAYER_PLAYER
	pose_tell(&"stop")


func _stand_and_fight(delta: float, p: Player) -> void:
	var who := aim_target(p)
	if is_casting():
		if cast_name == "Run Down":
			_aim_run(delta, who)
		elif cast_name == "The Mane" and cast_remaining > 0.5:
			_turn(who.global_position, delta)
		return
	if timers[&"mane"] <= 0.0:
		_mane()
		return
	if phase == 2 and left <= 0.0:
		_hide_away()
		return
	if phase != 2 and timers[&"run"] <= 0.0 and _flat(who.global_position, global_position) > 3.0:
		timers[&"run"] = roll("run_gap")
		_locked = false
		pose_tell(&"paw", {"seconds": f("run_cast")})
		start_cast("Run Down", f("run_cast"), false, func() -> void: _start_run(_aim, f("run_speed")))
		return
	_turn(who.global_position, delta)
	var gap := _flat(who.global_position, global_position)
	_behind = _behind + delta if gap < 5.0 and _off(who.global_position) > 105.0 else 0.0
	if _behind >= f("kick_patience"):
		_behind = 0.0
		_blow(&"kick", "Kick", -forward())
		return
	_hooves_in -= delta
	if _hooves_in <= 0.0 and gap <= f("reach") + 0.8 and _off(who.global_position) < 50.0:
		_hooves_in = f("hooves_interval")
		_blow(&"hooves", "Hooves", forward())


## A blow of her own body: in front with the hooves, or behind with a kick (DM2).
func _blow(id: StringName, title: String, way: Vector3) -> void:
	var cast := f(id + "_cast")
	pose_tell(StringName(id + "_up"), {"seconds": cast})
	start_cast(title, cast, false, Callable())
	track(Telegraph.cone(get_parent(), global_position, way, f(id + "_range"), f(id + "_angle"), cast, func(t: Telegraph) -> void:
		pose_tell(id)
		for m in hit_all_in(t, dmg(f(id + "_damage")), &"physical", title):
			if id == &"kick":
				m.knockback(global_position, f("kick_push")), data.shows_warning(id)))


# ---------------------------------------------------------------- running you down (DM3)

func _aim_run(delta: float, who: Player) -> void:
	if not _locked:
		_turn(who.global_position, delta * 2.0)
		_aim = forward()
		_locked = cast_remaining <= f("run_lock")
	_splash_in -= delta
	if _splash_in <= 0.0:
		_splash_in = 0.2
		Fx.spray(get_parent(), global_position + _aim * 1.6, WATER_COLOR, 12, 5.0, false, 0.5)


## Straight on until the edge of the room, as far as she runs, or the first stone in her way.
func _start_run(dir: Vector3, speed: float) -> void:
	var flat := dir.slide(Vector3.UP).normalized()
	var to := (global_position - arena_center).slide(Vector3.UP)
	var half := to.dot(flat)
	var inside := (ring_seal - 2.6) ** 2 - to.length_squared() + half * half
	_run_from = global_position
	_run_to = _height(global_position + flat * clampf(-half + sqrt(maxf(inside, 0.0)), 2.0, maxf(f("run_length"), ring_seal * 2.0 if phase == 2 else 0.0)))
	_run_speed = speed
	_hit.clear()
	face_toward(_run_to)
	doing = Doing.RUN
	# She runs through people, not into them.
	collision_mask = 0
	pose_tell(&"run")


## Checked from where she was to where she is, so nobody slips through between two pictures.
func _running(delta: float) -> void:
	var long := _flat(_run_from, _run_to)
	var way := (_run_to - _run_from).slide(Vector3.UP).normalized()
	var before := clampf((global_position - _run_from).dot(way), 0.0, long)
	var now := minf(long, before + _run_speed * slow_multiplier() * delta)
	var at := _run_from + way * now
	# DM4: she shies at a stone. Behind it you are safe, and it stays.
	for s in standing():
		var ahead := (s.global_position - at).dot(way)
		if ahead > 0.0 and ahead < CHEST + 0.6 and _flat(at + way * ahead, s.global_position) < MareStone.WIDE + 0.9:
			call_out("She shies at the stone!", Color(0.7, 1.0, 0.7))
			_rest(f("shy_rest"))
			pose_tell(&"scream")
			return
	for m in party():
		if not _hit.has(m):
			var near := Geometry3D.get_closest_point_to_segment(m.global_position, _run_from + way * maxf(0.0, before - 0.5), at + way * 1.5)
			if _flat(near, m.global_position) <= f("run_width") * 0.5 and absf(m.global_position.y - at.y) < 3.0:
				_hit.append(m)
				m.take_damage(dmg(f("run_damage")), &"physical", "Run Down")
				var side := way.cross(Vector3.UP)
				m.knockback(m.global_position - side * (1.0 if (m.global_position - _run_from).dot(side) >= 0.0 else -1.0), f("run_push"))
	global_position = _height(at)
	rotation.y = atan2(-way.x, -way.z)
	if now >= long - 0.05:
		_rest(f("run_rest"))


# ---------------------------------------------------------------- the ride (DM5 to DM8)

func _mane() -> void:
	timers[&"mane"] = roll("mane_gap")
	timers[&"run"] = maxf(timers.get(&"run", 0.0), 4.0)
	var cast := f("mane_cast")
	pose_tell(&"mane_up", {"seconds": cast})
	start_cast("The Mane", cast, false, func() -> void:
		pose_tell(&"mane")
		var caught: Player = null
		for m in party():
			var gap := _flat(m.global_position, global_position)
			if (phase == 3 or (gap <= f("mane_range") and _off(m.global_position) <= f("mane_angle") * 0.5)) and (caught == null or gap < _flat(caught.global_position, global_position)):
				caught = m
		if caught != null:
			mount(caught))


func mount(who: Player) -> void:
	rider = who
	rides += 1
	doing = Doing.RIDE
	left = f("ride_seconds")
	_pace = 3.0
	_reined = 0.0
	collision_mask = 0
	# Her legs carry you now, so your own feet do nothing. You can still look, hit and cast.
	who.cancel_pull()
	who.velocity = Vector3.ZERO
	who.external_velocity = Vector3.ZERO
	who.is_moving = false
	who.set_physics_process(false)
	add_collision_exception_with(who)
	who.camera_yaw = rotation.y
	_seat()
	Fx.spray(get_parent(), center(), MareModel.WEED.lightened(0.2), 30, 6.0, true, 0.6)
	call_out("The mane has you! She runs where you look: into a stone with her.", Color(1.0, 0.85, 0.4))


func _seat() -> void:
	rider.global_position = global_position + Vector3.UP * SEAT
	rider.rotation.y = rider.camera_yaw


func _pulls_back() -> bool:
	return pulls_back or (rider.can_move() and rider.move_input().y > 0.5)


func _gallop(delta: float) -> void:
	_reined = _reined + delta if _pulls_back() else 0.0
	if _reined >= f("rein_seconds"):
		# DM7: always a way out, so no stone is ever needed.
		var who := rider
		_throw(Vector3.ZERO)
		who.lose_health(who.max_health * f("rein_damage"), "Thrown by Dorcha")
		call_out("She throws you off.", Color(1.0, 0.8, 0.6))
		pose_tell(&"scream")
		_rest(1.6)
		return
	_pace = move_toward(_pace, f("ride_speed") * (0.55 if _reined > 0.0 else 1.0), delta * 12.0)
	rotation.y = rotate_toward(rotation.y, rider.camera_yaw, deg_to_rad(f("ride_turn")) * delta)
	global_position = _height(global_position + forward() * _pace * delta)
	_seat()
	for s in standing():
		var to := (s.global_position - global_position).slide(Vector3.UP)
		if to.length() < CHEST + MareStone.WIDE and to.normalized().dot(forward()) > 0.55:
			_crash(s)
			return
	if left <= 0.0 or _flat(global_position, arena_center) > ring_seal - 2.0:
		_dive()


func _crash(s: MareStone) -> void:
	s.break_up()
	stuns += 1
	_throw((global_position - s.global_position).slide(Vector3.UP).normalized())
	doing = Doing.DAZED
	left = f("stun_seconds")
	collision_mask = LAYER_WORLD | LAYER_PLAYER
	pose_tell(&"stop")
	pose_tell(&"dazed")
	call_out("She crashes into the stone and is stunned!", Color(0.7, 1.0, 0.7))


func _dive() -> void:
	dives += 1
	var who := rider
	Fx.spray(get_parent(), global_position + Vector3.UP, WATER_COLOR, 70, 12.0, false, 1.0)
	Fx.sound(get_parent(), "wave", global_position, 2.0)
	_throw(Vector3.ZERO)
	who.lose_health(who.max_health * f("dive_damage"), "Dragged under by Dorcha")
	call_out("She dives and takes you under!", Color(1.0, 0.5, 0.4))
	_rest(1.4)


## Puts the rider down beside her, on ground that can be stood on.
func _throw(away: Vector3) -> void:
	var out := away if away != Vector3.ZERO else forward().cross(Vector3.UP)
	_let_rider_go(out)


func _let_rider_go(out: Vector3) -> void:
	var who := rider
	rider = null
	if not is_instance_valid(who):
		return
	who.set_physics_process(true)
	remove_collision_exception_with(who)
	if who.is_dead:
		return
	var at := global_position + out * 3.4
	var flat := (at - arena_center).slide(Vector3.UP).limit_length((f("deep_from") if phase == 3 else ring_seal) - 2.5)
	# In the last part she slides back to the middle too: not on top of each other.
	var hers := (global_position - arena_center).slide(Vector3.UP)
	if phase == 3:
		hers = hers.limit_length(f("deep_from") - 4.0)
	if flat.distance_to(hers) < 3.4:
		flat = flat.rotated(Vector3.UP, 0.36)
	who.global_position = _height(arena_center + flat) + Vector3.UP * 0.3
	who.velocity = Vector3.ZERO


# ---------------------------------------------------------------- the fog (DM9)

func _hide_away() -> void:
	_runs_left = int(f("runs_in_fog"))
	_slip_off()


func _slip_off() -> void:
	cancel_cast()
	doing = Doing.HIDDEN
	left = roll("stalk_gap")
	Fx.spray(get_parent(), center(), Color(0.5, 0.6, 0.58), 40, 8.0, false, 1.0)
	_around = atan2(global_position.x - arena_center.x, global_position.z - arena_center.z)
	_set_hidden(true)


func _set_hidden(on: bool) -> void:
	visible = not on
	collision_layer = 0 if on else LAYER_ENEMY
	if on:
		for m in party():
			if m.targeting.current_target == self:
				m.targeting.clear_target()


## Out of sight round the edge. You hear her, and the water shakes where she walks.
func _stalk(delta: float) -> void:
	_around += f("stalk_speed") / maxf(ring_seal, 1.0) * delta
	global_position = _height(arena_center + Vector3(sin(_around), 0, cos(_around)) * (ring_seal - 2.6))
	_splash_in -= delta
	if _splash_in <= 0.0:
		_splash_in = 0.32
		Fx.sound(get_parent(), "mare_hoof", global_position, 5.0)
		Fx.ring(get_parent(), global_position + Vector3.UP * 0.1, WATER_COLOR, 2.4, 0.9)
	if left <= 0.0:
		_runs_left -= 1
		doing = Doing.COMING
		left = f("come_cast")
		_locked = false
		Fx.sound(get_parent(), "mare_snort", global_position, 6.0)


## The last moment: the water boils in one place and two pale eyes light up.
func _come(delta: float, p: Player) -> void:
	if not _locked:
		_aim = (aim_target(p).global_position - global_position).slide(Vector3.UP).normalized()
		_locked = left <= f("come_lock")
	_splash_in -= delta
	if _splash_in <= 0.0:
		_splash_in = 0.12
		Fx.spray(get_parent(), global_position, WATER_COLOR, 12, 6.0, false, 0.6)
		var side := _aim.cross(Vector3.UP) * 0.22
		for k: float in [-1.0, 1.0]:
			Fx.flash(get_parent(), global_position + _aim * 1.8 + side * k + Vector3.UP * 3.0, Color(0.5, 1.0, 0.75), 4.0, 5.0, 0.14)
	if left <= 0.0:
		_set_hidden(false)
		Fx.sound(get_parent(), "mare_scream", global_position, 2.0)
		_start_run(_aim, f("come_speed"))


# ---------------------------------------------------------------- the deep (DM10)

func _open_deep() -> void:
	if _deep != null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	const AROUND := 72
	for i in AROUND:
		var a := TAU * i / AROUND
		var b := TAU * (i + 1) / AROUND
		var near := f("deep_from")
		var far := ring_seal
		var p: Array[Vector3] = [Vector3(sin(a), 0, cos(a)) * near, Vector3(sin(a), 0, cos(a)) * far, Vector3(sin(b), 0, cos(b)) * far, Vector3(sin(b), 0, cos(b)) * near]
		for k: int in [0, 2, 1, 0, 3, 2]:
			st.add_vertex(p[k])
	_deep = MeshInstance3D.new()
	_deep.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 0.012, 0.018, 0.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic = 0.3
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_deep.material_override = mat
	get_parent().add_child(_deep)
	_deep.global_position = arena_center + Vector3.UP * 0.22
	_deep.create_tween().tween_property(mat, "albedo_color:a", 0.95, 2.0)
	track(_deep)
	Fx.sound(get_parent(), "wave", arena_center, 4.0)


func _drown(delta: float) -> void:
	if phase != 3 or doing == Doing.RIDE:
		_in_deep = 0.0
		return
	var me := player()
	if me == null or _flat(me.global_position, arena_center) <= f("deep_from"):
		_in_deep = 0.0
		return
	if _in_deep == 0.0:
		me.tell("Too deep! Back to the middle.", Color(1.0, 0.8, 0.6))
	_in_deep += delta
	if _in_deep >= f("deep_seconds"):
		_in_deep = 0.0
		var in_ := (me.global_position - arena_center).slide(Vector3.UP).normalized() * (f("deep_from") - 2.0)
		me.global_position = _height(arena_center + in_) + Vector3.UP * 0.2
		me.velocity = Vector3.ZERO
		me.external_velocity = Vector3.ZERO
		me.lose_health(me.max_health * f("deep_damage"), "The black water")


# ---------------------------------------------------------------- the rest

func incoming_damage_multiplier(hit: HitInfo) -> float:
	return super.incoming_damage_multiplier(hit) * (1.0 + f("stun_bonus") if doing == Doing.DAZED else 1.0)


func _wants_to_move() -> bool:
	return doing == Doing.FIGHT


func desired_velocity() -> Vector3:
	return super.desired_velocity() if doing == Doing.FIGHT else Vector3.ZERO


## Runs and rides are moved by hand, so nothing she meets can stop her halfway.
func _physics_process(delta: float) -> void:
	if doing in [Doing.RUN, Doing.HIDDEN, Doing.COMING, Doing.RIDE] and not is_dead and is_engaged:
		return
	super._physics_process(delta)


func pull_toward(point: Vector3, seconds: float) -> void:
	if doing == Doing.FIGHT or doing == Doing.DAZED:
		super.pull_toward(point, seconds)


func _cleanup() -> void:
	if rider != null:
		_let_rider_go(Vector3.RIGHT)
	_deep = null
	super._cleanup()


func _exit_tree() -> void:
	if is_instance_valid(rider):
		rider.set_physics_process(true)


func _die() -> void:
	_set_hidden(false)
	super._die()
	if rides > 0 and dives == 0:
		event.emit(&"well_ridden", {})
		call_out("Well Ridden! She never took you under.", Color(1.0, 0.85, 0.3))


func _on_reset() -> void:
	super._on_reset()
	doing = Doing.FIGHT
	rides = 0
	stuns = 0
	dives = 0
	_behind = 0.0
	_in_deep = 0.0
	_runs_left = 0
	collision_mask = LAYER_WORLD | LAYER_PLAYER
	_set_hidden(false)
	for s in stones:
		s.raise()
