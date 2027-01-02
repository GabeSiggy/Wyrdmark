class_name NessaOfTheGale
extends BossBase
## Nessa of the Gale, the queen's falconer (specs/glassmere/nessa.md NG1 to NG12). The wind is the fight:
## it pushes you to the edge, rolls her gale and carries her birds. An iron feather shows it, and turns it.
## Numbers: data/dungeons/glassmere/bosses/nessa.tres. One player for now.

const DATA := preload("res://data/dungeons/glassmere/bosses/nessa.tres")
const LEAF := Color(0.78, 0.34, 0.1)
enum Doing { FIGHT, RISE, RIDE, DRAFT, DOWN, FALLEN, GRIEF }

var ground: Callable
var doing: Doing = Doing.FIGHT
var left: float = 0.0
## Where the wind blows to.
var wind: Vector3 = Vector3.FORWARD
var feather: IronFeather
## Three standing stones, in the order they were built. A flat distance is all the fight needs.
var shelters: Array[Vector3] = []
var birds: Array[NessaFalcon] = []
## How often you brought her down with the feather.
var falls: int = 0
var eye: Vector3
var gale: GaleSheet
var _next: Vector3
var _swing_left: float = 0.0
var _by_hand: bool = false
var _swing_in: float = 1.5
var _dart_in: float = 2.0
var _darts: Array[Dictionary] = []
var _ride_at: float = 0.0
var _high: float = 0.0
var _draft_at: Vector3
var _grace: float = 0.0
var _storm_in: float = 0.5
var _pair_in: float = -1.0
var _air: GaleAir


static func place(level: Node, at: Vector3, p_ground: Callable = Callable()) -> NessaOfTheGale:
	var b := NessaOfTheGale.new()
	b.setup(DATA)
	b.ground = p_ground
	b.arena_center = at
	b.arena_radius = b.f("arena")
	b.position = b._height(at + Vector3(0, 0, -4.5))
	level.add_child(b)
	b._build_hill()
	return b


func _make_model() -> CharacterModel:
	return NessaModel.new().build()


func look() -> NessaModel:
	return model as NessaModel


func _height(at: Vector3) -> Vector3:
	at.y = ground.call(at.x, at.z) if ground.is_valid() else arena_center.y
	return at


## What always stands on the hill: the feather and three stones.
func _build_hill() -> void:
	feather = IronFeather.make(self, _height(arena_center))
	get_parent().add_child(feather)
	feather.point(wind, 0.0)
	_air = GaleAir.new()
	get_parent().add_child(_air)
	_air.global_position = arena_center
	_air.blow(wind, 1, arena_radius)
	for k in 3:
		var a := TAU * (k + 0.5) / 3.0
		var at := _height(arena_center + Vector3(sin(a), 0, cos(a)) * f("shelter_out"))
		shelters.append(at)
		Scenery.block_round(get_parent(), f("shelter_radius"), f("shelter_tall"), at)
		GaleAir.stone(get_parent(), at, f("shelter_radius"), f("shelter_tall"), k)


func phase_name() -> String:
	return ["The falconer", "The cloak opens", "The eye"][phase - 1]


func status_text() -> String:
	var told := super.status_text()
	if doing == Doing.FALLEN:
		told += "   Down! Hit her now"
	elif doing == Doing.GRIEF:
		told += "   She calls her bird"
	var wait: float = timers.get(&"feather", 0.0)
	told += "   Feather: ready" if wait <= 0.0 else "   Feather: %d s" % ceili(wait)
	return told


## The ways up are closed by whirling leaves while you fight.
func _wall_piece(at: Vector3, width: float, turn: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(width, 7.0, 0.8)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 3.0
	body.add_child(shape)
	body.add_child(GaleSheet.make(width * 0.5, 1))
	get_parent().add_child(body)
	body.global_position = _height(at)
	body.global_rotation.y = turn
	_walls.append(body)


# ---------------------------------------------------------------- the wind (NG2 to NG4)

func feather_ready() -> bool:
	return timers.get(&"feather", 0.0) <= 0.0 and _swing_left <= 0.0


## A quarter, clockwise when you look down on it.
func quarter_on(dir: Vector3) -> Vector3:
	return dir.rotated(Vector3.UP, -PI * 0.5)


func feather_hit(who: Player) -> void:
	if not feather_ready() or gale != null:
		return
	timers[&"feather"] = f("feather_cooldown")
	timers[&"wind"] = roll("wind_gap")
	_by_hand = would_fall()
	_next = quarter_on(wind)
	_swing_left = f("feather_swing")
	feather.point(_next, _swing_left)
	Fx.spray(get_parent(), feather.global_position + Vector3.UP * IronFeather.HIGH, Color(1.0, 0.75, 0.35), 20, 6.0, false, 0.5)
	if not _by_hand:
		who.tell("The wind turns.", Color(1.0, 0.85, 0.6))


## Would a quarter turn blow right into her face? Then the feather shines.
func would_fall() -> bool:
	return doing == Doing.RIDE and not is_casting() and _ride_way().dot(quarter_on(wind)) < -cos(deg_to_rad(f("ride_window")))


func _blow(delta: float) -> void:
	if _swing_left > 0.0:
		_swing_left -= delta
		if _swing_left <= 0.0:
			wind = _next
			_air.blow(wind, phase, arena_radius)
			Fx.sound(get_parent(), "nessa_gust", feather.global_position, -2.0)
			if _by_hand:
				_by_hand = false
				_fall_from_sky()
	elif timers[&"wind"] <= 0.0 and gale == null and not (is_casting() and cast_name == "Razor Gale"):
		timers[&"wind"] = roll("wind_gap")
		_next = wind.rotated(Vector3.UP, PI * 0.5 * (1.0 if randf() < 0.5 else -1.0))
		_swing_left = f("wind_warning")
		feather.point(_next, _swing_left)
	for m in party():
		if calm_at(m.global_position):
			m.stop_drift()
		else:
			m.drift_toward(m.global_position + wind * 50.0, f("wind_push_%d" % mini(phase, 2)), 1.0, 0.15)


## Out of the wind: behind a stone, or in the eye.
func calm_at(at: Vector3) -> bool:
	return in_lee(at, wind) or (phase == 3 and _flat(at, eye) < f("eye_radius"))


func in_lee(at: Vector3, dir: Vector3) -> bool:
	for s in shelters:
		var to := (at - s).slide(Vector3.UP)
		var along := to.dot(dir)
		if along > 0.0 and along < f("lee_length") + f("shelter_radius") and absf(to.dot(dir.cross(Vector3.UP))) < f("shelter_radius") + 0.2:
			return true
	return false


## The first stone a straight line runs into, or Vector3.INF.
func stone_between(from: Vector3, to: Vector3) -> Vector3:
	for s in shelters:
		var near := Geometry2D.get_closest_point_to_segment(Vector2(s.x, s.z), Vector2(from.x, from.z), Vector2(to.x, to.z))
		if near.distance_to(Vector2(s.x, s.z)) < f("shelter_radius"):
			return s
	return Vector3.INF


## NG1: over the edge, or blown out of an entrance. It costs, and you are back on top.
func _catch_the_fallen() -> void:
	for m in party():
		var out := (m.global_position - arena_center).slide(Vector3.UP)
		if m.flying or (out.length() < arena_radius + 0.9 and m.global_position.y > arena_center.y - 2.5):
			continue
		var back := out.normalized() * arena_radius * (1.0 - f("fall_back"))
		m.global_position = _height(arena_center + back) + Vector3.UP * 0.4
		m.velocity = Vector3.ZERO
		m.external_velocity = Vector3.ZERO
		m.cancel_pull()
		m.tell("The wind throws you back on top.", Color(1.0, 0.6, 0.4))
		m.lose_health(m.max_health * f("fall_health"), "The fall")


# ---------------------------------------------------------------- the fight

func _process(delta: float) -> void:
	if not is_engaged and not is_dead and model != null:
		# She can't see you, but she hears you on the ridge.
		var near := nearest_party_member()
		if near != null and _flat(near.global_position, global_position) < arena_radius * 2.0:
			_turn(near.global_position, delta * 0.4)
	super._process(delta)


func _start_timers() -> void:
	timers[&"wind"] = roll("wind_gap") * 0.6
	timers[&"feather"] = 0.0
	timers[&"gale"] = roll("first_gale")
	timers[&"falcon"] = roll("first_falcon")
	doing = Doing.FIGHT
	pose_tell(&"whistle")


func _boss_tick(delta: float, p: Player) -> void:
	_blow(delta)
	_catch_the_fallen()
	_fly_darts(delta)
	for b in birds.duplicate():
		b.fly(delta)
	if gale != null:
		_roll_gale(delta)
	_next_phase()
	left -= delta
	var who := aim_target(p)
	match doing:
		Doing.FIGHT:
			_stand_and_fight(delta, who)
		Doing.RISE:
			_high = move_toward(_high, f("ride_height"), delta * 6.0)
			_hover()
			if left <= 0.0:
				_start_ride()
		Doing.RIDE:
			_ride(delta, who)
		Doing.DRAFT:
			global_position = global_position.move_toward(_draft_at + Vector3.UP * _high, 16.0 * delta)
		Doing.DOWN, Doing.FALLEN:
			_high = move_toward(_high, 0.0, delta * 14.0)
			_hover()
			if left <= 0.0:
				pose_tell(&"awake")
				_take_off()
		Doing.GRIEF:
			if left <= 0.0:
				pose_tell(&"awake")
				doing = Doing.FIGHT
	if phase == 3:
		_eye(delta)


func _next_phase() -> void:
	if is_casting() or doing in [Doing.GRIEF, Doing.FALLEN, Doing.DOWN, Doing.DRAFT, Doing.RISE]:
		return
	if phase < 3 and health <= max_health * f("phase_three"):
		phase = 3
		_open_eye()
	elif phase == 1 and health <= max_health * f("phase_two"):
		phase = 2
		_send_birds_home()
		timers[&"draft"] = roll("first_draft")
		_air.blow(wind, 2, arena_radius)
		call_out("Her cloak opens, and the wind takes her. Turn it against her.", Color(1.0, 0.8, 0.5))
		_take_off()


func _turn(to: Vector3, delta: float) -> void:
	var way := to - global_position
	if Vector2(way.x, way.z).length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), deg_to_rad(f("turn_degrees")) * delta)


func _stand_and_fight(delta: float, who: Player) -> void:
	if phase == 3 and _flat(global_position, eye) > f("eye_radius") - 1.0:
		# She never leaves her own calm.
		global_position = _height(global_position.move_toward(Vector3(eye.x, global_position.y, eye.z), move_speed * delta))
	if is_casting():
		return
	_turn(who.global_position, delta)
	if phase == 1:
		if timers[&"falcon"] <= 0.0:
			_send_falcon(who)
			return
		if timers[&"gale"] <= 0.0 and birds.is_empty():
			_wind_up_gale()
			return
	elif timers.get(&"pair", 1.0) <= 0.0:
		_send_pair(who)
		return
	if _pair_in > 0.0:
		_pair_in -= delta
		if _pair_in <= 0.0:
			birds.append(NessaFalcon.send(self, who, 1, 1, 0.9))
	if _flat(who.global_position, global_position) <= f("reach") + 0.6:
		_swing_in -= delta
		if _swing_in <= 0.0:
			_swing_in = f("slash_gap")
			_slash()
	else:
		_throw_darts(delta, who)


func _slash() -> void:
	var cast := f("slash_cast")
	pose_tell(&"slash_up", {"seconds": cast})
	start_cast("Talons", cast, false, Callable())
	track(Telegraph.cone(get_parent(), global_position, forward(), f("slash_range"), f("slash_angle"), cast, func(t: Telegraph) -> void:
		pose_tell(&"slash")
		hit_all_in(t, dmg(f("slash_damage")), &"physical", "Talons"), data.shows_warning(&"slash")))


# ---------------------------------------------------------------- talon darts (NG5)

func _throw_darts(delta: float, who: Player) -> void:
	_dart_in -= delta
	if _dart_in > 0.0:
		return
	_dart_in = f("dart_gap")
	pose_tell(&"dart")
	var from := look().marker_position(&"throw")
	var d := GaleAir.dart()
	get_parent().add_child(d)
	d.global_position = from
	track(d)
	# She knows her wind: she reckons with it, but not with your feet.
	var takes := from.distance_to(who.center()) / f("dart_speed")
	var carried := 0.0 if calm_at(who.global_position) else f("wind_push_%d" % mini(phase, 2)) * takes
	var aim := who.center() + wind * (carried - 0.5 * f("wind_bend") * takes * takes)
	_darts.append({"body": d, "way": (aim - from).normalized() * f("dart_speed"), "left": 4.0})
	Fx.sound(get_parent(), "nessa_dart", from, -8.0)


func _fly_darts(delta: float) -> void:
	for d in _darts.duplicate():
		var body: Node3D = d.body
		if not is_instance_valid(body):
			_darts.erase(d)
			continue
		d.left -= delta
		# The wind bends it.
		d.way += wind * f("wind_bend") * delta
		var was := body.global_position
		body.global_position += d.way * delta
		body.look_at(body.global_position + d.way, Vector3.UP if absf(d.way.normalized().y) < 0.95 else Vector3.RIGHT)
		var spent: bool = d.left <= 0.0 or body.global_position.y < _height(body.global_position).y - 0.1
		if body.global_position.y < arena_center.y + f("shelter_tall") and stone_between(was, body.global_position) != Vector3.INF:
			spent = true
		for m in party():
			if not spent and body.global_position.distance_to(m.center()) < 0.85:
				m.take_damage(dmg(f("dart_damage")), &"physical", "Talon Dart")
				spent = true
		if spent:
			Fx.spray(get_parent(), body.global_position, LEAF, 5, 3.0, true, 0.35)
			body.queue_free()
			_darts.erase(d)


# ---------------------------------------------------------------- the razor gale (NG6)

func _wind_up_gale() -> void:
	timers[&"gale"] = roll("gale_gap")
	pose_tell(&"gale_up", {"seconds": f("gale_cast")})
	start_cast("Razor Gale", f("gale_cast"), false, func() -> void:
		pose_tell(&"gale")
		gale = GaleSheet.make(arena_radius)
		get_parent().add_child(gale)
		track(gale)
		gale.start(arena_center, wind)
		Fx.sound(get_parent(), "nessa_gale", arena_center, 6.0))
	Fx.sound(get_parent(), "nessa_gust", arena_center - wind * arena_radius, 4.0)
	call_out("Razor Gale! Behind a stone, out of the wind.", Color(1.0, 0.55, 0.3))


func _roll_gale(delta: float) -> void:
	if not is_instance_valid(gale):
		gale = null
		return
	var was := gale.gone
	gale.roll(f("gale_speed") * delta)
	for m in party():
		var along := (m.global_position - arena_center).dot(gale.way)
		if along > was - 0.6 and along <= gale.gone + 0.6 and not gale.met.has(m):
			gale.met.append(m)
			if in_lee(m.global_position, gale.way):
				m.tell("The stone splits the gale.", Color(0.7, 1.0, 0.7))
			else:
				m.take_damage(dmg(f("gale_damage")), &"physical", "Razor Gale")
				m.knockback(m.global_position - gale.way, f("gale_push"))
	if gale.gone > arena_radius + 3.0:
		gale.end()
		gale = null


# ---------------------------------------------------------------- the birds (NG7, NG12)

func _send_falcon(who: Player) -> void:
	timers[&"falcon"] = roll("falcon_gap")
	pose_tell(&"whistle")
	birds.append(NessaFalcon.send(self, random_member([who]), int(f("falcon_dives")), 0, f("falcon_circle")))
	call_out("Her falcon picks you. It dives with the wind.", Color(1.0, 0.75, 0.45))
	timers[&"gale"] = maxf(timers[&"gale"], 4.0)


func _send_pair(who: Player) -> void:
	timers[&"pair"] = roll("pair_gap")
	pose_tell(&"whistle")
	birds.append(NessaFalcon.send(self, who, 1, 0, f("falcon_circle")))
	_pair_in = f("falcon_circle") + f("pair_wait") - 0.9
	call_out("Two falcons! One with the wind, one across it.", Color(1.0, 0.6, 0.35))


func falcon_fell(_bird: NessaFalcon) -> void:
	call_out("The falcon hits the stone. Nessa stops for it!", Color(0.7, 1.0, 0.7))
	if doing == Doing.FIGHT:
		cancel_cast()
		doing = Doing.GRIEF
		left = f("grief_seconds")
		pose_tell(&"grief")


func _send_birds_home() -> void:
	_pair_in = -1.0
	for b in birds:
		if is_instance_valid(b):
			b.doing = NessaFalcon.Doing.GONE
			b.left = 0.0


func incoming_damage_multiplier(hit: HitInfo) -> float:
	var more := f("fallen_bonus") if doing == Doing.FALLEN else (f("grief_bonus") if doing == Doing.GRIEF else 0.0)
	return super.incoming_damage_multiplier(hit) * (1.0 + more)


# ---------------------------------------------------------------- riding the wind (NG8, NG9)

func _hover() -> void:
	global_position = _height(global_position) + Vector3.UP * _high


func _take_off() -> void:
	doing = Doing.RISE
	left = 1.0
	pose_tell(&"rise")
	Fx.spray(get_parent(), global_position, LEAF, 40, 8.0, true, 0.9)
	Fx.sound(get_parent(), "nessa_gust", global_position, 0.0)


func _start_ride() -> void:
	doing = Doing.RIDE
	_dart_in = 1.0
	_ride_at = atan2(global_position.x - arena_center.x, global_position.z - arena_center.z)


func _ride_way() -> Vector3:
	return Vector3(cos(_ride_at), 0, -sin(_ride_at))


func _ride(delta: float, who: Player) -> void:
	if is_casting():
		_turn(who.global_position, delta)
		return
	if timers[&"gale"] <= 0.0 and timers[&"draft"] > 3.0:
		_wind_up_gale()
		return
	if timers[&"draft"] <= 0.0 and gale == null:
		_wind_up_draft(who)
		return
	_ride_at += f("ride_speed") * slow_multiplier() / f("ride_radius") * delta
	var to := arena_center + Vector3(sin(_ride_at), 0, cos(_ride_at)) * f("ride_radius")
	_high = move_toward(_high, f("ride_height"), delta * 5.0)
	global_position = global_position.move_toward(_height(to) + Vector3.UP * _high, 15.0 * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-_ride_way().x, -_ride_way().z), minf(1.0, delta * 6.0))
	_throw_darts(delta, who)


func _fall_from_sky() -> void:
	if doing != Doing.RIDE:
		return
	falls += 1
	cancel_cast()
	doing = Doing.FALLEN
	left = f("fallen_seconds")
	timers[&"draft"] = maxf(timers[&"draft"], 5.0 + left)
	pose_tell(&"fallen")
	Fx.spray(get_parent(), center(), LEAF, 50, 9.0, true, 1.0)
	Fx.sound(get_parent(), "nessa_slam", global_position, -2.0)
	call_out("The wind turns on her. She falls!", Color(0.7, 1.0, 0.7))
	# Down where you can reach her, never at the edge.
	var at := (global_position - arena_center).slide(Vector3.UP).limit_length(arena_radius * 0.55)
	global_position = arena_center + at + Vector3.UP * _high
	_high = maxf(_high, 0.1)


func _wind_up_draft(who: Player) -> void:
	timers[&"draft"] = roll("draft_gap")
	var at := (who.global_position - arena_center).slide(Vector3.UP).limit_length(arena_radius * 0.8)
	_draft_at = _height(arena_center + at)
	doing = Doing.DRAFT
	var cast := f("draft_cast")
	pose_tell(&"slam_up", {"seconds": cast})
	start_cast("Downdraft", cast, false, Callable())
	Fx.sound(get_parent(), "nessa_gust", _draft_at, 2.0)
	track(Telegraph.circle(get_parent(), _draft_at, f("draft_range"), cast, func(t: Telegraph) -> void:
		global_position = _draft_at + Vector3.UP * 0.1
		_high = 0.0
		doing = Doing.DOWN
		left = f("draft_rest")
		pose_tell(&"slam")
		Fx.ring(get_parent(), _draft_at, Color(1.0, 0.8, 0.5), f("draft_range"), 0.4)
		Fx.spray(get_parent(), _draft_at, LEAF, 50, 10.0, true, 0.9)
		Fx.sound(get_parent(), "nessa_slam", _draft_at, 3.0)
		for m in hit_all_in(t, dmg(f("draft_damage")), &"physical", "Downdraft"):
			m.knockback(_draft_at, f("draft_push")), Color(1.0, 0.2, 0.1), data.shows_warning(&"draft")))


# ---------------------------------------------------------------- the eye (NG10, NG11)

func _open_eye() -> void:
	cancel_cast()
	_high = 0.0
	eye = arena_center + (global_position - arena_center).slide(Vector3.UP).limit_length(5.0)
	global_position = _height(eye)
	doing = Doing.FIGHT
	_swing_in = 2.0
	_grace = f("eye_grace")
	_send_birds_home()
	timers[&"pair"] = roll("first_pair")
	pose_tell(&"land")
	_air.blow(wind, 3, arena_radius)
	_air.open_eye(f("eye_radius"))
	_air.move_eye(_height(eye))
	Fx.sound(get_parent(), "nessa_gale", arena_center, 2.0)
	call_out("The storm closes round the hill. Stay in the eye. It goes with the wind.", Color(1.0, 0.7, 0.4))


func _eye(delta: float) -> void:
	_grace -= delta
	if _grace <= 0.0:
		eye += wind * f("eye_speed") * delta
		eye = arena_center + (eye - arena_center).slide(Vector3.UP).limit_length(f("eye_limit"))
	_air.move_eye(_height(eye))
	_storm_in -= delta
	if _storm_in > 0.0:
		return
	_storm_in = 0.5
	for m in party():
		if _grace <= 0.0 and _flat(m.global_position, eye) > f("eye_radius"):
			m.lose_health(m.max_health * f("storm_loss") * 0.5, "The storm")


# ---------------------------------------------------------------- the rest

func _wants_to_move() -> bool:
	return doing == Doing.FIGHT


func desired_velocity() -> Vector3:
	if doing != Doing.FIGHT or not is_engaged or is_dead or is_casting():
		return Vector3.ZERO
	var who := attack_target()
	if who == null:
		return Vector3.ZERO
	var to := (who.global_position - global_position).slide(Vector3.UP)
	if phase == 3:
		# In the storm's eye there is no room to keep away: she comes for you.
		var near := to.length() <= reach * 0.9
		var out := _flat(global_position + to.normalized(), eye) > f("eye_radius") - 0.8
		return Vector3.ZERO if near or out else to.normalized() * move_speed
	return to.normalized() * move_speed * 0.6 if to.length() > f("keep_away") + 3.0 else Vector3.ZERO


## In the air she is moved by hand.
func _physics_process(delta: float) -> void:
	if doing in [Doing.RISE, Doing.RIDE, Doing.DRAFT, Doing.DOWN, Doing.FALLEN] and is_engaged and not is_dead:
		return
	super._physics_process(delta)


func pull_toward(point: Vector3, seconds: float) -> void:
	if doing == Doing.FIGHT or doing == Doing.GRIEF:
		super.pull_toward(point, seconds)


func is_in_aim() -> bool:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if is_dead or me == null or me.camera == null:
		return false
	var to := center() - me.camera.global_position
	return rad_to_deg((-me.camera.global_basis.z).angle_to(to)) < rad_to_deg(atan2(body_radius + 0.3, to.length())) + 2.0 and sees(me)


func _cleanup() -> void:
	super._cleanup()
	_darts.clear()
	birds.clear()
	gale = null
	for m in Party.members(get_tree()):
		m.stop_drift()
	if _air != null:
		_air.close_eye()


func _die() -> void:
	if _high > 0.0:
		global_position = _height(global_position)
	super._die()
	_air.blow(wind, 0, arena_radius)
	if falls >= int(f("feat_falls")):
		event.emit(&"weathercock", {})
		call_out("Weathercock! You knocked her down %d times." % falls, Color(1.0, 0.85, 0.3))


func _on_reset() -> void:
	falls = 0
	_high = 0.0
	_swing_left = 0.0
	_by_hand = false
	_pair_in = -1.0
	doing = Doing.FIGHT
	wind = Vector3.FORWARD
	feather.point(wind, 1.0)
	_air.blow(wind, 1, arena_radius)
	look().cancel_tells()
