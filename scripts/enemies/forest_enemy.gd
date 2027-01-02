class_name ForestEnemy
extends Enemy
## Glassmere's enemies (specs/glassmere/living-forest.md LF14 to LF20). They notice, chase and give up
## like every other enemy. What each does with its turn is here, and every number is in data/.

enum Flight { GROUND, CIRCLE, WARN, DIVE, TIRED }

## Curled up until someone comes very close.
var asleep: bool = false
## How far off someone looking at it counts. Shorter in the dark.
var watch_metres: float = 45.0
## Nothing moves while the queen looks (LF28).
var stopped: bool = false
var flight: Flight = Flight.GROUND
var _life := ForestLife.load_default()
var _watched: bool = false
var _watch_timer: float = randf() * 0.1
var _flight_left: float = 0.0
var _around: float = randf() * TAU
var _from: Vector3
var _to: Vector3
var _crowded: float = 0.0
var _backing: float = 0.0


func _make_model() -> CharacterModel:
	return ForestModel.new().build(data)


func look() -> ForestModel:
	return model as ForestModel


func notices(who: Node3D) -> bool:
	if stopped:
		return false
	if asleep and not Closeness.is_close(global_position, who.global_position, data.aggro_radius * data.asleep_share, _tuning().notice_height):
		return false
	return super.notices(who)


func engage() -> void:
	super.engage()
	if in_combat and asleep:
		asleep = false
		look().asleep = false


func reset_enemy() -> void:
	super.reset_enemy()
	flight = Flight.GROUND
	_flight_left = 0.0
	if model != null:
		look().wings = 0.0
		look().diving = false


# ------------------------------------------------------------ whose turn it is

## LF14: only some of a pack attack one player at the same time. Turns go round by the clock, so nobody
## has to keep a list.
func has_turn() -> bool:
	if not pack is Pack:
		return true
	var mine := -1
	var alive := 0
	for m: EnemyBase in (pack as Pack).members():
		if m.is_dead or not m is ForestEnemy or (m as ForestEnemy).data.habit != data.habit:
			continue
		if m == self:
			mine = alive
		alive += 1
	return is_turn(mine, alive, data.attackers + Game.group_size() - 1, int(Game.time / _life.turn_seconds))


static func is_turn(mine: int, alive: int, at_once: int, clock: int) -> bool:
	return mine >= 0 and (alive <= at_once or posmod(mine - clock, alive) < at_once)


# ------------------------------------------------------------ being looked at

## LF16: does any living player have it in view, with nothing between?
func is_watched() -> bool:
	for p in Party.alive(get_tree()):
		var eyes := p.center() + Vector3(0, 0.65, 0)
		var aim := p.facing()
		if p.camera != null and p.camera.is_current():
			eyes = p.camera.global_position
			aim = -p.camera.global_basis.z
		if in_view(eyes, aim, center(), _life.view_half_angle, watch_metres) and sees(p):
			return true
	return false


static func in_view(eyes: Vector3, aim: Vector3, point: Vector3, half_angle: float, reach: float) -> bool:
	var to := point - eyes
	return to.length() <= reach and rad_to_deg(aim.angle_to(to)) <= half_angle


func is_still() -> bool:
	return stopped or (data.habit == &"watched" and (_watched or not in_combat))


func face_toward(point: Vector3) -> void:
	if not is_still() or not is_inside_tree() or model == null:
		super.face_toward(point)


func incoming_damage_multiplier(hit: HitInfo) -> float:
	return super.incoming_damage_multiplier(hit) * (data.watched_damage if _watched and data.habit == &"watched" else 1.0)


# ------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if is_dead:
		return
	if stopped:
		look().frozen = true
		return
	if data.habit == &"watched" and not is_puppet():
		_watch_timer -= delta
		if _watch_timer <= 0.0:
			_watch_timer = 0.06
			_watched = is_watched()
		look().frozen = is_still() and not is_going_home()
		if _watched or not has_turn():
			_attack_timer = maxf(_attack_timer, 0.45)
	elif model != null:
		look().frozen = false
	if in_combat and data.habit == &"circle" and not has_turn():
		_attack_timer = maxf(_attack_timer, 0.3)
		_special_timer = maxf(_special_timer, 0.6)
	if data.habit == &"hook" and in_combat:
		_mind_the_gap(delta)
	super._process(delta)


## LF19: nobody between its stilts can be hit, until it steps back.
func _mind_the_gap(delta: float) -> void:
	var p := attack_target()
	if p == null:
		return
	var near := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() < data.habit_radius
	if near:
		_attack_timer = maxf(_attack_timer, 0.5)
		_special_timer = maxf(_special_timer, 0.8)
		_crowded += delta
		if _crowded >= data.habit_seconds:
			_crowded = 0.0
			_backing = 1.3
	else:
		_crowded = maxf(0.0, _crowded - delta)
	_backing = maxf(0.0, _backing - delta)


func desired_velocity() -> Vector3:
	if is_still() and not is_going_home():
		return Vector3.ZERO
	if not in_combat or is_dead or is_casting() or auras.has(&"stunned"):
		return super.desired_velocity()
	var p := attack_target()
	if p == null:
		return Vector3.ZERO
	match data.habit:
		&"circle":
			if not has_turn():
				return _circle(p)
		&"watched":
			if not has_turn():
				return Vector3.ZERO
		&"hook":
			if _backing > 0.0:
				var away := global_position - p.global_position
				away.y = 0.0
				return away.normalized() * data.move_speed
	return super.desired_velocity()


## LF15: round and round, always moving, a few metres off.
func _circle(p: Node3D) -> Vector3:
	var out := global_position - p.global_position
	out.y = 0.0
	if out.length() > data.habit_radius * 2.2:
		return super.desired_velocity()
	var way := 1.0 if get_index() % 2 == 0 else -1.0
	var goal := p.global_position + out.normalized().rotated(Vector3.UP, 0.75 * way) * data.habit_radius
	var map := WalkMap.of(self)
	if map != null and NavigationServer3D.map_get_iteration_id(map.get_navigation_map()) > 0:
		# In a narrow lane the circle becomes a front and a back.
		goal = NavigationServer3D.map_get_closest_point(map.get_navigation_map(), goal)
	var to := goal - global_position
	to.y = 0.0
	return to.normalized() * data.move_speed * 0.72 if to.length() > 0.5 else Vector3.ZERO


func _do_special(p: Node3D) -> void:
	if data.habit in [&"dive", &"watched"]:
		return
	super._do_special(p)


func _die() -> void:
	var burns := data.habit == &"ember" and not is_puppet()
	if data.habit == &"dive" and flight != Flight.GROUND:
		create_tween().tween_property(self, "global_position:y", _floor_under(global_position), 0.35).set_ease(Tween.EASE_IN)
	super._die()
	if burns:
		LeafFire.start(get_parent().get_parent(), global_position, _life)


# ------------------------------------------------------------ wings (LF17)

func _floor_under(at: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at - Vector3.UP * 30.0, LAYER_WORLD))
	return hit.position.y if not hit.is_empty() else at.y


func _physics_process(delta: float) -> void:
	if stopped and not is_dead:
		return
	if data.habit != &"dive" or is_puppet() or is_dead or (not in_combat and flight == Flight.GROUND and not is_going_home()):
		super._physics_process(delta)
		return
	_fly(delta)


func _fly(delta: float) -> void:
	var goal := global_position
	var speed := data.move_speed
	var p := attack_target() if in_combat else null
	if p == null:
		goal = spawn_position
		flight = Flight.CIRCLE
		if global_position.distance_to(spawn_position) < 0.6:
			flight = Flight.GROUND
			look().wings = 0.0
			return
	elif auras.has(&"stunned") or auras.has(&"rooted"):
		goal.y = _floor_under(global_position) + 0.1
		flight = Flight.TIRED
		_flight_left = maxf(_flight_left, 0.5)
	else:
		_flight_left -= delta
		match flight:
			Flight.GROUND:
				flight = Flight.CIRCLE
				_flight_left = randf_range(1.4, 2.6)
				var out := global_position - p.global_position
				_around = atan2(out.z, out.x)
			Flight.CIRCLE:
				_around += delta * data.move_speed / data.habit_radius * 0.75
				goal = p.global_position + Vector3(cos(_around) * data.habit_radius, 5.2 + sin(_around * 2.0) * 0.6, sin(_around) * data.habit_radius)
				if _flight_left <= 0.0 and has_turn() and sees(p):
					_aim_dive(p)
			Flight.WARN:
				goal = _from + Vector3.UP * 3.4
			Flight.DIVE:
				# Down to knee height where you stood, then up again on the far side.
				var t := clampf(1.0 - _flight_left / 0.75, 0.0, 1.0)
				var at := _from.lerp(_to, t)
				at.y = lerpf(_from.y, _to.y, t) + 0.7 + 2.7 * pow(absf(t * 2.0 - 1.0), 1.6)
				global_position = at
				velocity = (_to - _from) / 0.75
				look_to(_to)
				look().diving = true
				if _flight_left <= 0.0:
					flight = Flight.TIRED
					_flight_left = data.habit_seconds
					look().diving = false
				return
			Flight.TIRED:
				goal = Vector3(global_position.x, _floor_under(global_position) + 0.55, global_position.z)
				speed *= 0.5
				if _flight_left <= 0.0:
					flight = Flight.CIRCLE
					_flight_left = data.special_interval * randf_range(0.7, 1.2)
	var to := goal - global_position
	velocity = velocity.lerp(to.limit_length(1.0) * speed * slow_multiplier(), minf(1.0, delta * 4.0))
	global_position += velocity * delta
	look().wings = move_toward(look().wings, 1.0, delta * 4.0)
	if velocity.length() > 1.0 and flight == Flight.CIRCLE:
		look_to(global_position + velocity)
	elif p != null:
		look_to(p.global_position)


func look_to(point: Vector3) -> void:
	super.face_toward(point)


func _aim_dive(p: Node3D) -> void:
	var way := p.global_position - global_position
	way.y = 0.0
	way = way.normalized()
	_from = p.global_position - way * data.special_radius * 0.5
	_to = p.global_position + way * data.special_radius * 0.5
	_from.y = _floor_under(Vector3(_from.x, p.global_position.y + 2.0, _from.z))
	_to.y = _floor_under(Vector3(_to.x, p.global_position.y + 2.0, _to.z))
	flight = Flight.WARN
	_flight_left = 99.0
	_active_telegraph = Telegraph.line(get_parent().get_parent(), Vector3(_from.x, p.global_position.y, _from.z), way, data.special_radius, 2.0, _slowed(data.special_cast_time), _dive)


func _dive(t: Telegraph) -> void:
	if is_dead or not in_combat or flight != Flight.WARN:
		return
	flight = Flight.DIVE
	_flight_left = 0.75
	for m in party_members():
		if t.contains(m.global_position):
			m.call(&"take_damage", dmg(data.special_damage), &"physical", "%s's %s" % [display_name, data.special_name])
