class_name HollowKiln
extends BossBase
## The Hollow Kiln (specs/glassmere/kiln.md HK1 to HK12). A split oak with a fire inside, that walks.
## Deep leaves are fuel: fire under it burns off the bark that protects it, and every leaf that is left
## burns under you at the end. Numbers: data/dungeons/glassmere/bosses/kiln.tres. One player for now.

const DATA := preload("res://data/dungeons/glassmere/bosses/kiln.tres")
enum Doing { FIGHT, GO_HOME, VENTS, INHALE, AIM, RUN, REST, LAST_LOG }

var ground: Callable
var doing: Doing = Doing.FIGHT
var leaves: LeafFloor
var vents: Array[OrchardTarget] = []
var boughs: Array[BurntBough] = []
## Bark plates it still has. Only fire under it takes them.
var bark: int = 4
## How much more the bare heartwood has to take before the last log goes out.
var log_left: float = 0.0
var swept: bool = false
var _scorch: float = 0.0
var _stomp_in: float = 1.5
var _run_to: Vector3
var _run_hit: Array[Player] = []
var _lane_shown: bool = false
var _trail: float = 0.0
var _runs_done: int = 0
var _rest: float = 0.0
var _burn_in: float = 0.0


static func place(level: Node, at: Vector3, p_ground: Callable = Callable()) -> HollowKiln:
	var b := HollowKiln.new()
	b.setup(DATA)
	b.ground = p_ground
	b.position = at
	b.arena_center = at
	b.arena_radius = b.f("arena")
	b.ring_seal = b.f("arena")
	level.add_child(b)
	b.leaves = LeafFloor.make(level, at, b._floor, b.f("drift_ring"), b.f("drift_size"), b.f("spot_radius"))
	b.leaves.burn_seconds = b.f("burn_seconds")
	b.leaves.catch_seconds = b.f("catch_seconds")
	b.leaves.ember_seconds = b.f("ember_seconds")
	b.leaves.on_burn = b._burn_someone
	return b


func _make_model() -> CharacterModel:
	return KilnModel.new().build()


func look() -> KilnModel:
	return model as KilnModel


func _height(at: Vector3) -> Vector3:
	at.y = _floor(at.x, at.z)
	return at


func _floor(x: float, z: float) -> float:
	return ground.call(x, z) if ground.is_valid() else arena_center.y


func phase_name() -> String:
	return ["Banked", "The draught", "Burnt out"][phase - 1]


func status_text() -> String:
	var told := super.status_text()
	if doing == Doing.LAST_LOG:
		return told + "   Heartwood: %d" % ceili(maxf(0.0, log_left))
	return told + "   Bark: %d of %d   Leaves left: %d%%" % [bark, int(f("plates")), roundi(leaves.share_left() * 100.0)]


## The court has banks of its own. Only its ways in close, with burning logs.
func _raise_wall() -> void:
	if _walls.is_empty():
		for i in door_centers.size():
			_wall_piece(door_centers[i], door_widths[i], deg_to_rad(door_turns[i]))


func _wall_piece(at: Vector3, width: float, turn: float) -> void:
	var body := Scenery.block(get_parent(), Vector3(width, 6.0, 0.8), _height(at) + Vector3.UP * 3.0)
	body.global_rotation.y = turn
	var s := Sculpt.new(141)
	s.stuff = Sculpt.Stuff.BARK
	for k in 5:
		s.tube([Vector3(-width * 0.5, 0.3 + k * 0.42, 0.25 * (k % 2)), Vector3(0, 0.45 + k * 0.4, -0.1), Vector3(width * 0.5, 0.3 + k * 0.42, 0.2)], 0.3, 0.24, s.vary(Color("211812"), 0.2), 8)
	for k in int(width / 0.9):
		s.fire(Vector3((k + 0.5) * 0.9 - width * 0.5, 1.9, 0), 1.4 + 0.4 * sin(k * 2.0), Color(0.8, 0.27, 0.05))
	var shown := s.commit(body)
	shown.position.y = -3.0
	_walls.append(body)


# ---------------------------------------------------------------- the fight

func _process(delta: float) -> void:
	if not is_engaged and not is_dead and model != null:
		var near := nearest_party_member()
		if near != null and _flat(near.global_position, global_position) < arena_radius * 1.5:
			_turn(near.global_position, delta * 0.3)
	super._process(delta)


func _start_timers() -> void:
	timers[&"breath"] = roll("first_breath")
	timers[&"bough"] = roll("first_bough")
	doing = Doing.FIGHT
	call_out("Its bark is thick. Lead it into the leaves and let them burn under it.", Color(1.0, 0.75, 0.4))


func _boss_tick(delta: float, p: Player) -> void:
	_next_phase()
	_scorch_bark(delta)
	_burn_in -= delta
	if _burn_in <= 0.0:
		_burn_in = 1.0
		for m in party():
			if boughs.any(func(b: BurntBough) -> bool: return b.burns(m.global_position, f("bough_burns"))):
				_burn_someone(m)
	var who := aim_target(p)
	match doing:
		Doing.FIGHT:
			_stand_and_fight(delta, who)
		Doing.GO_HOME:
			_turn(arena_center, delta * 2.0)
			if _flat(global_position, arena_center) < 0.7:
				_take_root()
		Doing.INHALE:
			_inhale()
		Doing.AIM:
			if cast_remaining > f("run_lock"):
				_turn(who.global_position, delta * 3.0)
			elif not _lane_shown:
				_lane_shown = true
				track(Telegraph.line(get_parent(), global_position, forward(), f("run_length"), f("run_width"), cast_remaining, Callable(), Color(1.0, 0.2, 0.1), data.shows_warning(&"run")))
		Doing.RUN:
			_run(delta)
		Doing.REST:
			_rest -= delta
			if _rest <= 0.0:
				doing = Doing.FIGHT


func _next_phase() -> void:
	if doing != Doing.FIGHT or is_casting():
		return
	if phase < 3 and health <= max_health * f("phase_three"):
		phase = 3
		swept = leaves.left() == 0
		_drop_vents()
		look().split(true)
		pose_tell(&"split")
		move_speed = f("move_speed_late")
		timers[&"run"] = roll("first_run")
		timers[&"breath"] = maxf(timers[&"breath"], 6.0)
		for b in boughs:
			b.queue_free()
		boughs.clear()
		Fx.sound(get_parent(), "kiln_bark", center(), 6.0)
		call_out("The trunk splits! Every leaf it crosses burns. Burnt ground is safe.", Color(1.0, 0.55, 0.25))
	elif phase == 1 and health <= max_health * f("phase_two"):
		phase = 2
		doing = Doing.GO_HOME
		call_out("It goes to the middle to take root.", Color(1.0, 0.75, 0.4))


func _turn(to: Vector3, delta: float) -> void:
	var way := to - global_position
	if Vector2(way.x, way.z).length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), deg_to_rad(f("turn_degrees")) * delta)


func _stand_and_fight(delta: float, who: Player) -> void:
	if is_casting():
		return
	_turn(who.global_position, delta)
	if phase == 3 and log_left == 0.0 and health <= max_health * f("log_at"):
		_last_log()
		return
	if phase == 2 and timers[&"vents"] <= 0.0:
		_open_vents()
		return
	if phase == 3 and timers[&"run"] <= 0.0:
		_wind_up_run()
		return
	if timers[&"breath"] <= 0.0:
		_breath(who)
		return
	if phase < 3 and timers[&"bough"] <= 0.0:
		_throw_bough()
		return
	_stomp_in -= delta
	if _stomp_in <= 0.0 and _flat(who.global_position, global_position) <= f("reach") + 0.8:
		_stomp_in = f("stomp_gap")
		_stomp()


func _stomp() -> void:
	var cast := f("stomp_cast")
	pose_tell(&"stomp_up", {"seconds": cast})
	start_cast("Root Stamp", cast, false, Callable())
	track(Telegraph.cone(get_parent(), global_position, forward(), f("stomp_range"), f("stomp_angle"), cast, func(t: Telegraph) -> void:
		pose_tell(&"stomp")
		hit_all_in(t, dmg(f("stomp_damage")), &"physical", "Root Stamp"), data.shows_warning(&"stomp")))


func _burn_someone(m: Player) -> void:
	if is_engaged and not is_dead:
		m.take_damage(dmg(f("fire_damage")), &"fire", "Burning Leaves")


# ---------------------------------------------------------------- the bark (HK3)

func incoming_damage_multiplier(hit: HitInfo) -> float:
	return super.incoming_damage_multiplier(hit) * (1.0 - f("bark_guards") * bark / f("plates"))


func _scorch_bark(delta: float) -> void:
	if bark <= 0 or not leaves.is_burning_at(global_position, body_radius * 0.5):
		return
	# Wet bark burns badly.
	_scorch += delta * (f("soaked_burns") if is_soaked() else 1.0)
	if _scorch < f("plate_seconds"):
		return
	_scorch = 0.0
	bark -= 1
	look().show_bark(bark)
	Fx.sound(get_parent(), "kiln_bark", center(), 3.0)
	Fx.spray(get_parent(), center(), Color("3b2a1e"), 30, 7.0, true, 0.9)
	call_out("A plate of bark burns off! %s" % ("%d left." % bark if bark > 0 else "It is bare."), Color(1.0, 0.8, 0.4))


## Fire magic on it lights the leaves it stands in.
func _on_damaged(hit: HitInfo) -> void:
	super._on_damaged(hit)
	if hit.school == &"fire":
		leaves.light(global_position, 1.0)
	if doing == Doing.LAST_LOG and hit.amount > 0.0:
		log_left -= hit.amount


# ---------------------------------------------------------------- spark breath (HK4) and boughs (HK5)

func _breath(who: Player) -> void:
	timers[&"breath"] = roll("breath_gap")
	face_toward(who.global_position)
	var cast := f("breath_cast")
	pose_tell(&"breath_up", {"seconds": cast})
	start_cast("Spark Breath", cast, false, Callable())
	Fx.sound(get_parent(), "kiln_inhale", center(), -4.0)
	track(Telegraph.cone(get_parent(), global_position, forward(), f("breath_range"), f("breath_angle"), cast, func(t: Telegraph) -> void:
		pose_tell(&"breath")
		Fx.sound(get_parent(), "kiln_blast", center(), 1.0)
		_blow(forward(), f("breath_range"))
		hit_all_in(t, dmg(f("breath_damage")), &"fire", "Spark Breath")
		leaves.light_where(func(at: Vector3) -> bool: return t.contains(at)), data.shows_warning(&"breath")))


## A gust of sparks from the trunk.
func _blow(way: Vector3, far: float) -> void:
	for k in 5:
		Fx.spray(get_parent(), global_position + way * far * (k + 0.6) / 5.5 + Vector3.UP * 1.2, Color(1.0, 0.5 + 0.06 * k, 0.15), 26, 5.0 + k, false, 0.7)
	Fx.flash(get_parent(), global_position + way * 3.0 + Vector3.UP * 2.0, Color(1.0, 0.5, 0.2), 7.0, 14.0, 0.4)


func _throw_bough() -> void:
	timers[&"bough"] = roll("bough_gap")
	var who := random_member()
	if who == null:
		return
	var at := _height(who.global_position)
	pose_tell(&"shake")
	Fx.hurl(get_parent(), &"rock", global_position + Vector3.UP * 7.5, at + Vector3.UP * 9.0, Color("3b2418"), f("bough_cast") * 0.6, 1.6)
	track(Telegraph.circle(get_parent(), at, f("bough_radius"), f("bough_cast"), func(t: Telegraph) -> void:
		hit_all_in(t, dmg(f("bough_damage")), &"fire", "Falling Bough")
		Fx.sound(get_parent(), "kiln_stomp", at, 2.0)
		Fx.spray(get_parent(), at + Vector3.UP, Color(1.0, 0.5, 0.15), 30, 6.0, false, 0.7)
		leaves.light(at, 2.0)
		var b := BurntBough.make(get_parent(), at, f("bough_seconds"), f("bough_holds"))
		track(b)
		boughs.append(b)
		if boughs.size() > int(f("boughs")):
			(boughs.pop_front() as Node).queue_free()))


# ---------------------------------------------------------------- the draught (HK6 to HK8)

func _take_root() -> void:
	global_position = _height(arena_center)
	doing = Doing.FIGHT
	pose_tell(&"root")
	timers[&"vents"] = roll("first_vents")
	timers[&"breath"] = maxf(timers[&"breath"], 5.0)
	Fx.sound(get_parent(), "kiln_stomp", global_position, 5.0)


func _open_vents() -> void:
	timers[&"vents"] = roll("vents_gap")
	doing = Doing.VENTS
	pose_tell(&"vents", {"seconds": f("vents_cast")})
	var many := int(f("vents"))
	for k in many:
		var side := forward().rotated(Vector3.UP, TAU * (k + 0.5) / many)
		var t := OrchardTarget.make(self, "Vent", f("vent_health"), _height(global_position + side * (body_radius + 0.75)), KilnModel.vent())
		t.sound = "kiln_bark"
		t.chips = Color(1.0, 0.5, 0.15)
		t.front = side
		t.rotation.y = atan2(-side.x, -side.z)
		get_parent().add_child(t)
		track(t)
		vents.append(t)
	Fx.sound(get_parent(), "kiln_inhale", center(), 2.0)
	call_out("Its vents glow on both sides. Break them!", Color(1.0, 0.7, 0.3))
	start_cast("The Draught", f("vents_cast"), false, _blast)


func open_vents() -> int:
	return vents.filter(func(t: Variant) -> bool: return is_instance_valid(t) and not (t as OrchardTarget).is_dead).size()


func _drop_vents() -> void:
	for t: Variant in vents:
		if is_instance_valid(t) and not (t as OrchardTarget).is_dead:
			(t as OrchardTarget).wither()
	vents.clear()


func _blast() -> void:
	var share := float(open_vents()) / f("vents")
	_drop_vents()
	if share > 0.0:
		Fx.sound(get_parent(), "kiln_blast", center(), 6.0)
		for k in 6:
			_blow(Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 6.0), arena_radius * 0.9)
		for m in party():
			m.take_damage(dmg(f("vents_damage")) * share, &"fire", "The Draught")
	else:
		call_out("Both vents are shut. The fire has nowhere to go.", Color(0.7, 1.0, 0.7))
	doing = Doing.INHALE
	pose_tell(&"inhale", {"seconds": f("inhale_seconds")})
	Fx.sound(get_parent(), "kiln_inhale", center(), 6.0)
	for b in boughs:
		b.wanted = true
	call_out("It breathes in. Run, or hold on to a burnt bough!", Color(1.0, 0.8, 0.5))
	start_cast("Inhale", f("inhale_seconds"), false, _breathed_in)


func _inhale() -> void:
	for m in party():
		if boughs.any(func(b: BurntBough) -> bool: return b.covers(m.global_position)):
			m.stop_drift()
		else:
			m.drift_toward(global_position, f("inhale_speed"), body_radius, 0.2)
		if _flat(m.global_position, global_position) < body_radius + 1.1 and timers.get(&"touch", 0.0) <= 0.0:
			timers[&"touch"] = 0.7
			m.take_damage(dmg(f("touch_damage")), &"fire", "The Hollow Kiln")


func _breathed_in() -> void:
	doing = Doing.FIGHT
	_stomp_in = maxf(_stomp_in, 1.0)
	for m in party():
		m.stop_drift()
	# The black boughs go into the fire.
	for b: BurntBough in boughs.duplicate():
		if b.burning <= 0.0:
			boughs.erase(b)
			var tw: Tween = b.create_tween()
			tw.tween_property(b, "global_position", global_position + Vector3.UP * 2.0, 0.4).set_ease(Tween.EASE_IN)
			tw.tween_callback(b.queue_free)
	_send_folk()


func _send_folk() -> void:
	call_out("Cinder folk crawl to the fire. Don't let it eat them!", Color(1.0, 0.7, 0.35))
	var many := int(f("folk"))
	var a := randf() * TAU
	for k in many:
		var way := a + TAU * k / many
		var c := CinderCrawler.make(self, _height(arena_center + Vector3(sin(way), 0, cos(way)) * (arena_radius - 1.5)) + Vector3.UP * 0.2, f("folk_health"), f("folk_speed"))
		get_parent().add_child(c)
		c.spawn_position = c.position
		c.in_combat = true
		track(c)


func eat(c: CinderCrawler) -> void:
	Fx.spray(get_parent(), c.center(), Color(1.0, 0.5, 0.15), 26, 5.0, false, 0.6)
	Fx.sound(get_parent(), "kiln_blast", center(), -6.0)
	c.is_dead = true
	c.died.emit(c)
	c.queue_free()
	heal(max_health * f("folk_heals"))
	call_out("It eats one and heals.", Color(1.0, 0.45, 0.3))


# ---------------------------------------------------------------- run wild (HK9)

func _wind_up_run() -> void:
	timers[&"run"] = roll("run_gap")
	doing = Doing.AIM
	pose_tell(&"run_up", {"seconds": f("run_cast")})
	Fx.sound(get_parent(), "kiln_bark", center(), 0.0)
	_lane_shown = false
	start_cast("Run Wild", f("run_cast"), false, _start_run)


func _start_run() -> void:
	doing = Doing.RUN
	_run_hit.clear()
	_trail = 0.0
	var way := forward().slide(Vector3.UP).normalized()
	_run_to = global_position
	for k in int(f("run_length")):
		if _flat(_run_to + way, arena_center) > arena_radius - 2.0 and k > 2:
			break
		_run_to += way
	pose_tell(&"run")
	Fx.sound(get_parent(), "kiln_blast", center(), 0.0)


func _run(delta: float) -> void:
	var step := (_run_to - global_position).slide(Vector3.UP).limit_length(f("run_speed") * delta)
	global_position = _height(global_position + step)
	_trail -= step.length()
	if _trail <= 0.0:
		_trail = 1.5
		leaves.light(global_position, 1.6)
		leaves.ember(global_position)
	for m in party():
		if not m in _run_hit and _flat(m.global_position, global_position) < f("run_width") * 0.5 + 0.4:
			_run_hit.append(m)
			m.take_damage(dmg(f("run_damage")), &"fire", "Run Wild")
			m.knockback(global_position, f("run_push"))
	if _flat(global_position, _run_to) < 0.3:
		_runs_done += 1
		# Two runs in a row, then it stands still for a moment.
		if _runs_done % 2 == 1:
			timers[&"run"] = f("run_again")
		_rest = f("run_rest")
		doing = Doing.REST
		pose_tell(&"ran")
		Fx.sound(get_parent(), "kiln_stomp", global_position, 2.0)


# ---------------------------------------------------------------- the last log (HK10)

func _last_log() -> void:
	log_left = f("log_health") * Game.enemy_health_scale()
	doing = Doing.LAST_LOG
	pose_tell(&"log", {"seconds": f("log_cast")})
	Fx.sound(get_parent(), "kiln_inhale", center(), 6.0)
	call_out("The last log! Hit the bare heartwood before it all goes up.", Color(1.0, 0.45, 0.25))
	start_cast("Last Log", f("log_cast"), false, _burn_all)


func _burn_all() -> void:
	doing = Doing.FIGHT
	log_left = -1.0
	for k in 6:
		_blow(Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 6.0), arena_radius * 0.9)
	Fx.sound(get_parent(), "kiln_blast", center(), 8.0)
	for m in party():
		m.take_damage(dmg(f("log_damage")), &"fire", "Last Log")


func take_hit(hit: HitInfo) -> void:
	super.take_hit(hit)
	if doing == Doing.LAST_LOG and log_left <= 0.0 and not is_dead:
		log_left = -1.0
		cancel_cast()
		doing = Doing.REST
		_rest = f("log_rest")
		pose_tell(&"ran")
		Fx.sound(get_parent(), "kiln_bark", center(), 6.0)
		call_out("The heartwood cracks. Now!", Color(0.7, 1.0, 0.7))


# ---------------------------------------------------------------- the rest

func desired_velocity() -> Vector3:
	if not is_engaged or is_dead or is_casting():
		return Vector3.ZERO
	if doing == Doing.GO_HOME:
		return (arena_center - global_position).slide(Vector3.UP).limit_length(1.0) * f("move_speed_late")
	if doing != Doing.FIGHT or phase == 2:
		return Vector3.ZERO
	var who := attack_target()
	if who == null:
		return Vector3.ZERO
	var to := (who.global_position - global_position).slide(Vector3.UP)
	return to.normalized() * move_speed if to.length() > reach * 0.9 else Vector3.ZERO


## Too heavy to be thrown or pulled.
func knockback(_from: Vector3, _strength: float) -> void:
	pass


func pull_toward(_point: Vector3, _seconds: float) -> void:
	pass


## It is 8 m tall, but you aim at the trunk before you, not at its crown.
func center() -> Vector3:
	return global_position + Vector3.UP * 2.4


## A vent in your crosshair comes before the trunk behind it.
func can_tab_to() -> bool:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if doing != Doing.VENTS or me == null or me.camera == null:
		return true
	for t: Variant in vents:
		if is_instance_valid(t) and not (t as OrchardTarget).is_dead and _flat((t as OrchardTarget).global_position, me.global_position) < _flat(global_position, me.global_position):
			var to := (t as OrchardTarget).center() - me.camera.global_position
			if (-me.camera.global_basis.z).angle_to(to) < atan2(0.9, to.length()):
				return false
	return true


func is_in_aim() -> bool:
	return false


func _cleanup() -> void:
	super._cleanup()
	vents.clear()
	boughs.clear()
	for m in Party.members(get_tree()):
		m.stop_drift()


func _die() -> void:
	super._die()
	if swept:
		event.emit(&"swept_floor", {})
		call_out("Swept Floor! No leaf was left when the trunk split.", Color(1.0, 0.85, 0.3))


func _on_reset() -> void:
	global_position = _height(arena_center)
	bark = int(f("plates"))
	_scorch = 0.0
	log_left = 0.0
	swept = false
	_runs_done = 0
	move_speed = f("move_speed")
	doing = Doing.FIGHT
	leaves.reset()
	look().show_bark(bark)
	look().split(false)
	look().cancel_tells()
