class_name BriarHart
extends BossBase
## The Briar Hart, the first boss of Glassmere that can be fought (specs/glassmere/briar-hart.md BH1 to
## BH12). Its charges grow the maze you fight in: walls are in your way at first, then the only thing
## that stuns it, and at the end the only thing between you and its roar.
## Numbers: data/dungeons/glassmere/bosses/briar_hart.tres. One player for now.

const DATA := preload("res://data/dungeons/glassmere/bosses/briar_hart.tres")
const LEAF := Color(0.75, 0.3, 0.1)
## What it is doing between its attacks.
enum Doing { FIGHT, RUN, REST, HIDDEN, COMING, DAZED }

var walls: Array[BriarWall] = []
## The level says how high the ground is. Without it the arena is flat.
var ground: Callable
var doing: Doing = Doing.FIGHT
## Seconds left of what it is doing.
var left: float = 0.0
## How often it ran into a wall.
var stuns: int = 0
var _swing_in: float = 1.5
var _behind: float = 0.0
var _trail: int = 0
var _run_from: Vector3
var _run_to: Vector3
var _run_speed: float = 0.0
var _run_damage: float = 0.0
var _run_name: String = ""
var _grown: float = 0.0
var _grows: bool = false
var _second: bool = false
var _hit: Array[Player] = []
var _aim: Vector3
var _locked: bool = false
var _sprout_in: float = 0.0
var _around: float = 0.0
var _step_in: float = 0.0
var _ring_done: bool = false
var _ring_from: float = 0.0
var _ring_left: float = 0.0


static func place(level: Node, at: Vector3, p_ground: Callable = Callable()) -> BriarHart:
	var b := BriarHart.new()
	b.setup(DATA)
	b.ground = p_ground
	b.position = at
	b.arena_center = at
	b.arena_radius = b.f("arena")
	b.ring_seal = b.f("arena")
	level.add_child(b)
	return b


func _make_model() -> CharacterModel:
	return HartModel.new().build()


func look() -> HartModel:
	return model as HartModel


func phase_name() -> String:
	match phase:
		1:
			return "The hunt"
		2:
			return "Lost in the briars"
	return "The roar"


func status_text() -> String:
	var told := super.status_text()
	if phase == 3:
		told += "   Walls left: %d" % trails()
	elif doing == Doing.HIDDEN or doing == Doing.COMING:
		told += "   Listen"
	elif doing == Doing.DAZED:
		told += "   Stunned! Hit it now"
	return told


# ---------------------------------------------------------------- walls (BH2, BH3)

## How many runs still have at least half their pieces.
func trails() -> int:
	var found: Dictionary[int, int] = {}
	for w in walls:
		found[w.trail] = found.get(w.trail, 0) + 1
	return found.values().filter(func(n: int) -> bool: return n >= 2).size()


func standing() -> Array[BriarWall]:
	return walls


func _height(at: Vector3) -> Vector3:
	at.y = ground.call(at.x, at.z) if ground.is_valid() else arena_center.y
	return at


func _grow(from: Vector3, to: Vector3, trail: int) -> void:
	# Out of the track, so the wall never closes on someone.
	for p in party():
		var on := Geometry3D.get_closest_point_to_segment(p.global_position, from, to)
		if _flat(on, p.global_position) < 1.3:
			var side := (to - from).normalized().cross(Vector3.UP)
			var way := signf((p.global_position - from).dot(side))
			p.global_position += side * (way if way != 0.0 else 1.0) * (1.4 - _flat(on, p.global_position))
	var w := BriarWall.make(self, _height(from), _height(to), trail)
	get_parent().add_child(w)
	add_collision_exception_with(w)
	walls.append(w)
	w.died.connect(func(_who: EnemyBase) -> void: walls.erase(w))
	track(w)
	Fx.sound(get_parent(), "hart_briar_grow", w.global_position, -6.0)
	Fx.spray(get_parent(), w.global_position, Color("3c2a1c"), 10, 4.0, true)


## The newest stay. The oldest run withers when there are too many.
func _thin_out() -> void:
	while trails() > int(f("wall_trails")):
		var oldest := standing()[0].trail
		for w in standing().duplicate():
			if w.trail == oldest:
				w.break_up()


## Grows whole walls at once, for a phase that needs them.
func _grow_maze(least: int) -> void:
	var turn := randf() * TAU
	for k in maxi(0, least - trails()):
		_trail += 1
		var a := turn + k * TAU / least
		var middle := arena_center + Vector3(sin(a), 0, cos(a)) * ring_seal * 0.45
		var along := Vector3(cos(a), 0, -sin(a)).rotated(Vector3.UP, randf_range(-0.5, 0.5))
		var step := f("wall_length")
		for i in 3:
			_grow(middle + along * step * (i - 1.5), middle + along * step * (i - 0.5), _trail)


## The ring round the arena is thorns too, and it grows the same way.
func _wall_piece(at: Vector3, width: float, turn: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(width, 6.0, 0.8)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 3.0
	body.add_child(shape)
	var shown := MeshInstance3D.new()
	shown.mesh = BriarWall.thorns(_walls.size() % BriarWall.SHAPES, false)
	shown.scale = Vector3(width / 4.0, 0.02, 1.3)
	body.add_child(shown)
	get_parent().add_child(body)
	body.global_position = _height(at)
	body.global_rotation.y = turn
	add_collision_exception_with(body)
	body.create_tween().tween_property(shown, "scale:y", 1.45, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_walls.append(body)


# ---------------------------------------------------------------- the fight

func _start_timers() -> void:
	timers[&"charge"] = roll("first_charge")
	look().grazing = 0.0
	pose_tell(&"roar_up", {"seconds": 1.0})
	_later(1.1, func() -> void: pose_tell(&"roar"))
	doing = Doing.FIGHT


func _later(seconds: float, what: Callable) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_engaged and not is_dead:
			what.call())


func _process(delta: float) -> void:
	if not is_engaged and not is_dead and model != null:
		# Grazing until someone comes near. Then it looks at you, and waits.
		var near := nearest_party_member()
		var up := near != null and _flat(near.global_position, global_position) < arena_radius * 1.3
		look().grazing = move_toward(look().grazing, 0.0 if up else 1.0, delta * 1.2)
		if up:
			_turn(near.global_position, delta * 0.5)
	super._process(delta)


func _turn(to: Vector3, delta: float) -> void:
	var way := to - global_position
	if Vector2(way.x, way.z).length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), deg_to_rad(f("turn_degrees")) * delta)


func _off(to: Vector3) -> float:
	return rad_to_deg(absf(angle_difference(rotation.y, atan2(-(to.x - global_position.x), -(to.z - global_position.z)))))


func _boss_tick(delta: float, p: Player) -> void:
	_creep(delta)
	_next_phase()
	left -= delta
	match doing:
		Doing.RUN:
			_running()
		Doing.REST:
			if left <= 0.0:
				if _second:
					_second = false
					_start_run(_run_to, _run_from, f("charge_speed"), f("charge_damage"), "Charge", false)
				else:
					_carry_on()
		Doing.DAZED:
			if left <= 0.0:
				pose_tell(&"awake")
				_carry_on()
		Doing.HIDDEN:
			_stalk(delta)
		Doing.COMING:
			_come(delta, p)
		Doing.FIGHT:
			_stand_and_fight(delta, p)


func _next_phase() -> void:
	# Never in the middle of a run or a wind-up, so nothing is cut short.
	if is_casting() or doing in [Doing.RUN, Doing.COMING, Doing.DAZED] or (doing == Doing.REST and _second):
		return
	if phase < 3 and health <= max_health * f("phase_three"):
		phase = 3
		_last_stand()
	elif phase == 1 and health <= max_health * f("phase_two"):
		phase = 2
		_grow_maze(int(f("wall_least")))
		call_out("The Hart leaps into the briars. Listen for its hooves.", Color(1.0, 0.75, 0.45))
		_hide_away()


func _carry_on() -> void:
	pose_tell(&"stop")
	doing = Doing.FIGHT
	_swing_in = maxf(_swing_in, 0.6)
	if phase == 2:
		left = roll("fight_seconds")


## Everyday fighting: walk, sweep, kick, and the charge.
func _stand_and_fight(delta: float, p: Player) -> void:
	var who := aim_target(p)
	if is_casting():
		if cast_name == "Charge":
			_aim_charge(delta, who)
		return
	if phase == 2 and left <= 0.0:
		_hide_away()
		return
	if phase == 3 and timers.get(&"roar", 1.0) <= 0.0:
		_roar()
		return
	if phase != 2 and timers[&"charge"] <= 0.0 and _flat(who.global_position, global_position) > 3.0:
		_wind_up_charge()
		return
	_turn(who.global_position, delta)
	# BH6: it doesn't like anyone behind it.
	var gap := _flat(who.global_position, global_position)
	_behind = _behind + delta if gap < 5.0 and _off(who.global_position) > 105.0 else 0.0
	if _behind >= f("kick_patience"):
		_behind = 0.0
		_kick()
		return
	_swing_in -= delta
	if _swing_in <= 0.0 and gap <= f("reach") + 0.8 and _off(who.global_position) < 50.0:
		_swing_in = f("sweep_interval")
		_sweep()


func _sweep() -> void:
	var cast := f("sweep_cast")
	pose_tell(&"sweep_up", {"seconds": cast})
	start_cast("Antler Sweep", cast, false, Callable())
	track(Telegraph.cone(get_parent(), global_position, forward(), f("sweep_range"), f("sweep_angle"), cast, func(t: Telegraph) -> void:
		pose_tell(&"sweep")
		hit_all_in(t, dmg(f("sweep_damage")), &"physical", "Antler Sweep"), data.shows_warning(&"sweep")))


func _kick() -> void:
	var cast := f("kick_cast")
	pose_tell(&"kick_up", {"seconds": cast})
	start_cast("Kick", cast, false, Callable())
	track(Telegraph.cone(get_parent(), global_position, -forward(), f("kick_range"), f("kick_angle"), cast, func(t: Telegraph) -> void:
		pose_tell(&"kick")
		for m in hit_all_in(t, dmg(f("kick_damage")), &"physical", "Kick"):
			m.knockback(global_position, f("kick_push")), data.shows_warning(&"kick")))


# ---------------------------------------------------------------- the charge (BH2)

func _wind_up_charge() -> void:
	timers[&"charge"] = roll("charge_gap")
	_locked = false
	_sprout_in = 0.0
	pose_tell(&"paw", {"seconds": f("charge_cast")})
	start_cast("Charge", f("charge_cast"), false, func() -> void:
		_second = phase == 3
		_start_run(global_position, _run_end(global_position, _aim), f("charge_speed"), f("charge_damage"), "Charge", phase == 1))


## It follows you with its antlers until the last moment. Thorns already poke out where it will run.
func _aim_charge(delta: float, who: Player) -> void:
	if not _locked:
		_turn(who.global_position, delta * 2.0)
		_aim = forward()
		_locked = cast_remaining <= f("charge_lock")
	_sprout_in -= delta
	if _sprout_in <= 0.0:
		_sprout_in = 0.22
		var end := _run_end(global_position, _aim)
		for i in 5:
			var at := global_position.lerp(end, (i + randf()) / 5.0)
			Fx.spray(get_parent(), _height(at) + Vector3(0, 0.1, 0), LEAF, 3, 2.2, true, 0.4)
		Fx.spray(get_parent(), global_position + _aim * 1.5, Color("3c2a1c"), 8, 4.0, true, 0.4)


## Straight on until the thorns of the ring, or as far as it runs.
func _run_end(from: Vector3, dir: Vector3) -> Vector3:
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	var to := from - arena_center
	to.y = 0.0
	var half := to.dot(flat)
	var inside := (ring_seal - 2.4) ** 2 - to.length_squared() + half * half
	var far := -half + sqrt(maxf(inside, 0.0))
	return _height(from + flat * clampf(far, 2.0, f("charge_length")))


func _start_run(from: Vector3, to: Vector3, speed: float, damage: float, title: String, grows: bool) -> void:
	_run_from = from
	_run_to = to
	_run_speed = speed
	_run_damage = damage
	_run_name = title
	_grows = grows
	_grown = 2.5
	_hit.clear()
	if grows:
		_trail += 1
	face_toward(to)
	doing = Doing.RUN
	# It runs through people, not into them.
	collision_mask = 0
	pose_tell(&"run")


## Checked every frame, from where it was to where it is, so nobody slips through.
func _running() -> void:
	var long := _flat(_run_from, _run_to)
	var way := (_run_to - _run_from).slide(Vector3.UP).normalized()
	var before := clampf((global_position - _run_from).dot(way), 0.0, long)
	var now := minf(long, before + _run_speed * slow_multiplier() * get_process_delta_time())
	var at := _run_from + way * now
	if _run_name == "Ambush" and _meets_wall(_run_from + way * before, at + way * 1.5):
		return
	for m in party():
		if not _hit.has(m):
			var near := Geometry3D.get_closest_point_to_segment(m.global_position, _run_from + way * maxf(0.0, before - 0.5), at + way)
			if _flat(near, m.global_position) <= f("charge_width") * 0.5 and absf(m.global_position.y - at.y) < 3.0:
				_hit.append(m)
				m.take_damage(dmg(_run_damage), &"physical", _run_name)
				var side := way.cross(Vector3.UP)
				m.knockback(m.global_position - side * (1.0 if (m.global_position - _run_from).dot(side) >= 0.0 else -1.0), f("charge_push"))
	global_position = _height(at)
	rotation.y = atan2(-way.x, -way.z)
	if _grows:
		var step := f("wall_length")
		while now - _grown >= step + 2.0 and _grown + step <= long - 2.0:
			_grow(_run_from + way * _grown, _run_from + way * (_grown + step), _trail)
			_grown += step
	if now >= long - 0.05:
		_grows = false
		_stop_run(f("double_wait") if _second else f("charge_rest"))
		_thin_out()


func _stop_run(rest: float) -> void:
	doing = Doing.REST
	left = rest
	collision_mask = LAYER_WORLD | LAYER_PLAYER
	pose_tell(&"stop")


# ---------------------------------------------------------------- lost in the briars (BH7, BH8)

func _hide_away() -> void:
	cancel_cast()
	doing = Doing.HIDDEN
	left = roll("stalk_gap")
	Fx.spray(get_parent(), center(), LEAF, 50, 9.0, true, 1.0)
	Fx.sound(get_parent(), "hart_briar_break", global_position, -3.0)
	_around = atan2(global_position.x - arena_center.x, global_position.z - arena_center.z)
	_set_hidden(true)


func _set_hidden(on: bool) -> void:
	visible = not on
	collision_layer = 0 if on else LAYER_ENEMY
	if on:
		for m in party():
			if m.targeting.current_target == self:
				m.targeting.clear_target()


## Out of sight in the thorns of the ring. You hear it, and see the leaves shake where it walks.
func _stalk(delta: float) -> void:
	_around += f("stalk_speed") / maxf(ring_seal, 1.0) * delta
	global_position = _height(arena_center + Vector3(sin(_around), 0, cos(_around)) * (ring_seal - 1.2))
	_step_in -= delta
	if _step_in <= 0.0:
		_step_in = 0.34
		Fx.sound(get_parent(), "hart_hoof", global_position, 3.0)
		Fx.spray(get_parent(), global_position + Vector3.UP * 2.6, LEAF, 9, 3.0, true, 0.9)
	if left <= 0.0:
		doing = Doing.COMING
		left = f("ambush_cast")
		_locked = false
		_aim = Vector3.ZERO
		Fx.sound(get_parent(), "hart_bark", global_position, 4.0)


## The last moment before it comes: the leaves boil in one place, and two eyes light up.
func _come(delta: float, p: Player) -> void:
	if not _locked:
		var who := _loneliest()
		if who == null:
			who = p
		_aim = (who.global_position - global_position).slide(Vector3.UP).normalized()
		_locked = left <= f("ambush_lock")
	_step_in -= delta
	if _step_in <= 0.0:
		_step_in = 0.1
		Fx.spray(get_parent(), global_position + Vector3.UP * randf_range(1.0, 3.4), LEAF.lightened(0.15), 12, 5.5, true, 0.7)
		var side := _aim.cross(Vector3.UP) * 0.22
		for k: float in [-1.0, 1.0]:
			Fx.flash(get_parent(), global_position + _aim * 1.5 + side * k + Vector3.UP * 3.0, Color(1.0, 0.6, 0.2), 4.0, 5.0, 0.12)
	if left <= 0.0:
		_set_hidden(false)
		Fx.spray(get_parent(), center(), LEAF, 40, 10.0, true, 0.9)
		Fx.sound(get_parent(), "hart_briar_break", global_position)
		_start_run(global_position, _run_end(global_position, _aim), f("ambush_speed"), f("ambush_damage"), "Ambush", false)


## Whoever stands furthest from the others. Alone that is you.
func _loneliest() -> Player:
	var best: Player = null
	var most := -1.0
	for m in party():
		var near := INF
		for o in party():
			if o != m:
				near = minf(near, _flat(m.global_position, o.global_position))
		if best == null or near > most:
			best = m
			most = near
	return best


## BH8: a wall in its way breaks, and so does its run.
func _meets_wall(from: Vector3, to: Vector3) -> bool:
	for w in standing():
		var half := w.global_basis.x * w.length * 0.5
		var ends := [w.global_position - half, w.global_position + half]
		if Geometry2D.segment_intersects_segment(Vector2(from.x, from.z), Vector2(to.x, to.z), Vector2(ends[0].x, ends[0].z), Vector2(ends[1].x, ends[1].z)) == null:
			continue
		w.break_up()
		stuns += 1
		_stop_run(0.0)
		doing = Doing.DAZED
		left = f("stun_seconds")
		pose_tell(&"dazed")
		call_out("It crashes into the briars and is stunned!", Color(0.7, 1.0, 0.7))
		return true
	return false


func incoming_damage_multiplier(hit: HitInfo) -> float:
	return super.incoming_damage_multiplier(hit) * (1.0 + f("stun_bonus") if doing == Doing.DAZED else 1.0)


## Once: the thorns round you close in (BH9).
func _creep(delta: float) -> void:
	if not _ring_done and phase == 2 and health <= max_health * f("ring_at"):
		_ring_done = true
		_ring_from = ring_seal
		_ring_left = f("ring_seconds")
		call_out("The thorns close in!", Color(1.0, 0.55, 0.3))
		Fx.sound(get_parent(), "hart_briar_grow", arena_center, 4.0)
	if _ring_left <= 0.0:
		return
	_ring_left = maxf(0.0, _ring_left - delta)
	ring_seal = _ring_from - f("ring_creep") * (1.0 - _ring_left / f("ring_seconds"))
	for piece in _walls:
		if is_instance_valid(piece):
			var out := (piece.global_position - arena_center).slide(Vector3.UP).normalized()
			piece.global_position = _height(arena_center + out * ring_seal)
	for w in standing().duplicate():
		if _flat(w.global_position, arena_center) > ring_seal - 1.0:
			w.break_up()


# ---------------------------------------------------------------- the roar (BH10, BH11)

func _last_stand() -> void:
	if doing == Doing.HIDDEN:
		global_position = _height(arena_center)
		_set_hidden(false)
		Fx.spray(get_parent(), center(), LEAF, 50, 9.0, true, 1.0)
	doing = Doing.FIGHT
	_swing_in = 1.5
	_grow_maze(1)
	for w in standing():
		w.dry_out()
	timers[&"charge"] = roll("first_charge")
	timers[&"roar"] = roll("first_roar")
	call_out("The thorns bloom and dry out. When it roars, stand behind a wall.", Color(1.0, 0.85, 0.5))


func _roar() -> void:
	timers[&"roar"] = roll("roar_gap")
	timers[&"charge"] = maxf(timers[&"charge"], f("roar_cast") + 2.5)
	pose_tell(&"roar_up", {"seconds": f("roar_cast")})
	start_cast("The Stags' Roar", f("roar_cast"), false, _roar_lands)
	call_out("The Stags' Roar! Get behind a wall.", Color(1.0, 0.45, 0.25))


func _roar_lands() -> void:
	pose_tell(&"roar")
	Fx.ring(get_parent(), global_position + Vector3.UP, Color(1.0, 0.8, 0.5), ring_seal * 1.6, 0.7)
	var spent: Array[BriarWall] = []
	for m in party():
		var cover := cover_for(m)
		if cover == null:
			if sees(m):
				m.take_damage(dmg(f("roar_damage")), &"physical", "The Stags' Roar")
			continue
		m.tell("The wall takes the roar for you.", Color(0.7, 1.0, 0.7))
		for w in standing():
			if w.trail == cover.trail and not spent.has(w) and _flat(w.global_position, cover.global_position) < f("wall_length") * 1.2:
				spent.append(w)
	for w in spent:
		w.break_up()


## The wall between it and someone, or null.
func cover_for(who: Player) -> BriarWall:
	for w in standing():
		var half := w.global_basis.x * (w.length * 0.5 + 0.2)
		var a := w.global_position - half
		var b := w.global_position + half
		if Geometry2D.segment_intersects_segment(Vector2(global_position.x, global_position.z), Vector2(who.global_position.x, who.global_position.z), Vector2(a.x, a.z), Vector2(b.x, b.z)) != null:
			return w
	return null


# ---------------------------------------------------------------- the rest

func _wants_to_move() -> bool:
	return doing == Doing.FIGHT


func desired_velocity() -> Vector3:
	return super.desired_velocity() if doing == Doing.FIGHT else Vector3.ZERO


## Runs are moved by hand, so nothing it meets can stop it halfway.
func _physics_process(delta: float) -> void:
	if doing in [Doing.RUN, Doing.HIDDEN, Doing.COMING] and not is_dead and is_engaged:
		return
	super._physics_process(delta)


func pull_toward(point: Vector3, seconds: float) -> void:
	if doing == Doing.FIGHT or doing == Doing.DAZED:
		super.pull_toward(point, seconds)


## Whether you are pointing at it, so a wall behind or beside it doesn't take your aim.
func is_in_aim() -> bool:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if is_dead or not visible or me == null or me.camera == null:
		return false
	var to := center() - me.camera.global_position
	var wide := rad_to_deg(atan2(body_radius + 0.5, to.length()))
	return rad_to_deg((-me.camera.global_basis.z).angle_to(to)) < wide + 2.0 and sees(me)


func _cleanup() -> void:
	super._cleanup()
	walls.clear()


func _die() -> void:
	var kept := trails()
	_set_hidden(false)
	super._die()
	if kept >= int(f("feat_walls")):
		event.emit(&"good_hedges", {})
		call_out("Good Hedges! %d walls still stand." % kept, Color(1.0, 0.85, 0.3))


func _on_reset() -> void:
	ring_seal = f("arena")
	_ring_done = false
	_ring_left = 0.0
	_trail = 0
	stuns = 0
	_second = false
	_grows = false
	_behind = 0.0
	doing = Doing.FIGHT
	collision_mask = LAYER_WORLD | LAYER_PLAYER
	_set_hidden(false)
	look().cancel_tells()
	look().grazing = 1.0
