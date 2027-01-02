class_name WidowUnderTheLoom
extends BossBase
## The Widow Under the Loom, Glassmere's secret boss (specs/glassmere/widow.md WU1 to WU12). She races along
## threads, and every thread she leaves is one more place you can't walk. Numbers:
## data/dungeons/glassmere/bosses/widow.tres. One player for now.

const DATA := preload("res://data/dungeons/glassmere/bosses/widow.tres")
enum Doing { FIGHT, TAUT, RACE, CLIMB, LURK, FALLING, HANG, OPEN, LANES, REST }

var doing: Doing = Doing.FIGHT
var threads: Array[SilkThread] = []
var knots: Array[OrchardTarget] = []
var candles: Array[Node3D] = []
var lit: int = 0
var unravelling: bool = false
## Whoever a thread ever held.
var slowed: int = 0
## Poison on each player: stacks and seconds left.
var poison: Dictionary[Player, Vector2] = {}
var home: Vector3
var _bite_in: float = 1.5
var _race: SilkThread
var _race_to: Vector3
var _race_hit: Array[Player] = []
var _rest: float = 0.0
var _shadow: Vector3
var _stitched: int = 0
var _lanes: Array[PackedVector3Array] = []
var _shown: Array[Node3D] = []
var _gray: CanvasLayer
var _lights: Dictionary[Light3D, float] = {}
var _tick: float = 0.0


static func place(level: Node, at: Vector3, room: Node = null) -> WidowUnderTheLoom:
	var b := WidowUnderTheLoom.new()
	b.setup(DATA)
	b.home = at + Vector3(0, 0, -4)
	b.position = b.home
	b.rotation.y = PI
	b.arena_center = at
	b.arena_radius = b.f("arena")
	level.add_child(b)
	b._set_out(room)
	return b


func _make_model() -> CharacterModel:
	return WidowModel.new().build()


func look() -> WidowModel:
	return model as WidowModel


## Her two looms, and the candles along the walls.
func _set_out(room: Node) -> void:
	if room != null:
		for l in room.find_children("*", "Light3D", true, false):
			_lights[l as Light3D] = (l as Light3D).light_energy
	var s := Sculpt.new(91)
	s.floor_dark = 0.2
	for side: float in [-1.0, 1.0]:
		WidowModel.loom(s, Vector3(side * 5.2, 0, -10.9), side > 0.0)
	var shown := s.commit(get_parent())
	shown.global_position = arena_center
	for k in int(f("candles")):
		var side := -1.0 if k % 2 == 0 else 1.0
		var at := arena_center + Vector3(side * 10.2, 0, -8.5 + (k / 2) * 5.0)
		var c := Node3D.new()
		get_parent().add_child(c)
		c.global_position = at
		var wax := Sculpt.new(92 + k)
		wax.stuff = Sculpt.Stuff.WAX
		for j in 4:
			var spot := Vector3(0.2 * cos(j * 1.9), 0, 0.2 * sin(j * 1.9))
			wax.cyl(0.09, 0.07, 0.3 + 0.16 * (j % 3), spot, Color("d9c9a0"), 9)
		wax.commit(c)
		var flame := Node3D.new()
		c.add_child(flame)
		var fire := Sculpt.new(99)
		for j in 4:
			fire.fire(Vector3(0.2 * cos(j * 1.9), 0.3 + 0.16 * (j % 3), 0.2 * sin(j * 1.9)), 0.3, Color(1.0, 0.6, 0.25), 0.8)
		fire.commit(flame)
		var light := OmniLight3D.new()
		light.light_color = Color("ffb06a")
		light.light_energy = 1.6
		light.omni_range = 6.5
		light.position.y = 1.1
		flame.add_child(light)
		candles.append(flame)
	lit = candles.size()


func phase_name() -> String:
	return ["The weaver", "The rafters", "Borrowed seconds"][phase - 1]


func status_text() -> String:
	var told := super.status_text()
	told += "   Threads: %d" % threads.size()
	var me := player()
	if me != null and poison.has(me):
		told += "   Poison: %d" % int(poison[me].x)
	if unravelling:
		told += "   Candles: %d" % lit
	return told


func is_up() -> bool:
	return doing in [Doing.LURK, Doing.FALLING, Doing.HANG] or (doing == Doing.CLIMB)


# ---------------------------------------------------------------- the fight

func _start_timers() -> void:
	timers[&"race"] = roll("first_race")
	timers[&"drop"] = INF
	timers[&"lanes"] = INF
	doing = Doing.FIGHT
	call_out("Dust falls from a thread before she races along it. Step aside, or cut it.", Color(0.95, 0.88, 0.75))


func _boss_tick(delta: float, p: Player) -> void:
	_next_phase()
	_tick_poison(delta)
	_feel_threads()
	_keep_dark(delta)
	var who := aim_target(p)
	match doing:
		Doing.FIGHT:
			_stand_and_fight(delta, who)
		Doing.TAUT:
			if not is_instance_valid(_race) or _race.is_dead:
				_stumble()
		Doing.RACE:
			_run(delta)
		Doing.LURK:
			_lurk(who)
		Doing.HANG:
			_hang(delta)
		Doing.LANES:
			_creep()
		Doing.OPEN, Doing.REST:
			_rest -= delta
			if _rest <= 0.0:
				if doing == Doing.OPEN:
					pose_tell(&"up_again")
				doing = Doing.FIGHT


func _next_phase() -> void:
	if doing != Doing.FIGHT or is_casting():
		return
	if phase < 3 and health <= max_health * f("phase_three"):
		phase = 3
		timers[&"lanes"] = roll("first_lanes")
		call_out("The loom weaves time now. Watch where the threads creep.", Color(0.8, 0.9, 1.0))
	elif phase == 1 and health <= max_health * f("phase_two"):
		phase = 2
		timers[&"drop"] = roll("first_drop")
	if phase == 2 and _stitched < 2 and health <= max_health * f("stitch_at_%d" % (_stitched + 1)):
		_stitched += 1
		_climb(Doing.HANG)
	if phase == 3 and not unravelling and health <= max_health * f("unravel_at"):
		unravelling = true
		timers[&"candle"] = f("candle_gap")
		pose_tell(&"unravel")
		Fx.sound(get_parent(), "widow_hiss", center(), 6.0)
		call_out("She pulls the cloak apart, and the candles go out. Finish her before the last one!", Color(1.0, 0.5, 0.35))


func _turn(to: Vector3, delta: float) -> void:
	var way := to - global_position
	if Vector2(way.x, way.z).length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), deg_to_rad(f("turn_degrees")) * delta)


func _stand_and_fight(delta: float, who: Player) -> void:
	if is_casting():
		return
	_turn(who.global_position, delta)
	if phase == 3 and timers[&"lanes"] <= 0.0:
		_borrow_seconds(who)
		return
	if phase >= 2 and timers[&"drop"] <= 0.0:
		timers[&"drop"] = roll("drop_gap")
		_climb(Doing.LURK)
		return
	if timers[&"race"] <= 0.0:
		_pull_taut(who)
		return
	_bite_in -= delta
	if _bite_in <= 0.0 and _flat(who.global_position, global_position) <= f("reach") + 0.8:
		_bite_in = f("bite_gap")
		_bite()


func _bite() -> void:
	var cast := f("bite_cast")
	pose_tell(&"bite_up", {"seconds": cast})
	start_cast("Bite", cast, false, Callable())
	track(Telegraph.cone(get_parent(), global_position, forward(), f("bite_range"), f("bite_angle"), cast, func(t: Telegraph) -> void:
		pose_tell(&"bite")
		for m in hit_all_in(t, dmg(f("bite_damage")), &"physical", "Bite"):
			var had: Vector2 = poison.get(m, Vector2.ZERO)
			poison[m] = Vector2(minf(had.x + 1.0, f("poison_most")), f("poison_seconds")), data.shows_warning(&"bite")))


func _tick_poison(delta: float) -> void:
	_tick -= delta
	for m: Player in poison.keys():
		poison[m] = poison[m] - Vector2(0, delta)
		if poison[m].y <= 0.0 or m.is_dead:
			poison.erase(m)
		elif _tick <= 0.0:
			m.take_damage(dmg(f("poison_damage")) * poison[m].x, &"nature", "Widow's Poison")
	if _tick <= 0.0:
		_tick = 1.0


# ---------------------------------------------------------------- threads and races (WU3 to WU5)

## From wall to wall, through a point.
func _across(from: Vector3, through: Vector3) -> Array[Vector3]:
	var way := (through - from).slide(Vector3.UP)
	way = way.normalized() if way.length() > 0.2 else forward()
	return [_to_wall(from, -way), _to_wall(from, way)]


func _to_wall(from: Vector3, way: Vector3) -> Vector3:
	var half := f("wall")
	var far := INF
	for axis: int in [0, 2]:
		if absf(way[axis]) > 0.001:
			far = minf(far, maxf(0.0, (half * signf(way[axis]) - (from[axis] - arena_center[axis])) / way[axis]))
	return from + way * far


func _pull_taut(who: Player) -> void:
	timers[&"race"] = roll("race_gap_%d" % phase)
	doing = Doing.TAUT
	face_toward(who.global_position)
	var ends := _across(global_position, who.global_position)
	_race_to = ends[1]
	_race = _spin(ends[0], ends[1])
	pose_tell(&"race_up", {"seconds": f("race_cast")})
	Fx.sound(get_parent(), "widow_taut", center(), 2.0)
	start_cast("Trip Line", f("race_cast"), false, func() -> void:
		doing = Doing.RACE
		_race_hit.clear()
		pose_tell(&"race")
		Fx.sound(get_parent(), "widow_skitter", center(), 2.0))


func _spin(from: Vector3, to: Vector3) -> SilkThread:
	var t := SilkThread.spin(self, from, to, f("thread_health"), f("thread_fire"))
	get_parent().add_child(t)
	track(t)
	threads.append(t)
	t.died.connect(func(_e: EnemyBase) -> void: threads.erase(t))
	while threads.size() > int(f("threads")):
		threads[0].wither()
	return t


func _stumble() -> void:
	cancel_cast()
	doing = Doing.REST
	_rest = f("stumble")
	pose_tell(&"stumble")
	Fx.sound(get_parent(), "widow_hiss", center(), 2.0)
	call_out("The thread snaps, and she stumbles!", Color(0.7, 1.0, 0.7))


func _run(delta: float) -> void:
	if not is_instance_valid(_race) or _race.is_dead:
		_stumble()
		return
	var step := (_race_to - global_position).slide(Vector3.UP).limit_length(f("race_speed") * delta)
	global_position += step
	for m in party():
		if not m in _race_hit and _flat(m.global_position, global_position) < f("race_width") * 0.5:
			_race_hit.append(m)
			m.take_damage(dmg(f("race_damage")), &"physical", "Trip Line")
	if _flat(global_position, _race_to) < 1.6:
		_race.taut = false
		_race = null
		doing = Doing.REST
		_rest = f("race_rest")
		pose_tell(&"calm")


## Silk holds you for a moment, and she knows where you are.
func _feel_threads() -> void:
	for m in party():
		if m.auras.has(&"silk") or threads.is_empty():
			continue
		for t in threads:
			if not t.taut and t.distance_to(m.global_position) < 0.45 and m.is_on_floor():
				slowed += 1
				m.auras.apply(&"silk", f("silk_seconds"), f("silk_slow"))
				m.tell("She feels the thread.", Color(1.0, 0.8, 0.6))
				Fx.sound(get_parent(), "widow_taut", m.global_position, -6.0)
				timers[&"race"] = minf(timers[&"race"], f("race_called"))
				break


# ---------------------------------------------------------------- the rafters (WU6 to WU8)

func _climb(then: Doing) -> void:
	doing = Doing.CLIMB
	collision_layer = 0
	set_targeted(false)
	set_reticle_hover(false)
	look().climb(true)
	Fx.sound(get_parent(), "widow_skitter", center(), 2.0)
	start_cast("Into the Rafters", f("climb_cast"), false, func() -> void:
		if then == Doing.LURK:
			doing = Doing.LURK
			start_cast("She is above you", f("lurk_cast"), false, _let_go)
			call_out("Look up! She drops where her dust falls.", Color(1.0, 0.85, 0.6))
		else:
			_hang_up())


## Over you, until just before she lets go.
func _lurk(who: Player) -> void:
	if cast_remaining > f("lurk_lock"):
		var to := (who.global_position - global_position).slide(Vector3.UP)
		global_position += to.limit_length(f("lurk_speed") * get_process_delta_time())
		_shadow = Vector3(global_position.x, arena_center.y, global_position.z)
		if randf() < 0.3:
			Fx.spray(get_parent(), _shadow + Vector3.UP * 3.0, Color("a79c88"), 4, 1.0, true, 0.8)
	elif not _has_drop:
		_has_drop = true
		track(Telegraph.circle(get_parent(), _shadow, f("drop_radius"), cast_remaining + f("fall_seconds"), func(t: Telegraph) -> void:
			hit_all_in(t, dmg(f("drop_damage")), &"physical", "Drop")))


var _has_drop: bool = false


func _let_go() -> void:
	_has_drop = false
	doing = Doing.FALLING
	look().climb(false, f("fall_seconds"))
	start_cast("Drop", f("fall_seconds"), false, func() -> void: _land(Doing.REST, f("drop_rest")))


func _land(then: Doing, seconds: float) -> void:
	collision_layer = LAYER_ENEMY
	doing = then
	_rest = seconds
	Fx.sound(get_parent(), "widow_land", global_position, 3.0)
	Fx.spray(get_parent(), global_position + Vector3.UP * 0.3, Color("a79c88"), 30, 6.0, false, 0.7)


## The Last Stitch: out of reach, until both knots are broken.
func _hang_up() -> void:
	doing = Doing.HANG
	global_position = arena_center
	timers[&"stitch"] = f("first_stitch")
	timers[&"lings"] = f("first_lings")
	pose_tell(&"stitching")
	for side: float in [-1.0, 1.0]:
		var at := arena_center + Vector3(side * 7.5, 0, 3.0 * side)
		var shown := Node3D.new()
		var s := Sculpt.new(31)
		s.stuff = Sculpt.Stuff.ROPE
		s.floor_dark = 0.0
		for k in 11:
			var w := TAU * k / 11.0
			s.tube([Vector3(cos(w) * 0.7, 0, sin(w) * 0.7), Vector3(cos(w + 0.4) * 0.32, 0.9, sin(w + 0.4) * 0.32), Vector3(cos(w + 0.8) * 0.48, 1.8, sin(w + 0.8) * 0.48), Vector3(0, 2.8, 0)], 0.085, 0.05, s.vary(Color("d8ccb2"), 0.12), 6)
		for k in 4:
			s.tube([Vector3(0, 2.6, 0), Vector3(-side * 3.5, 4.4 + 0.2 * k, -side * 1.4), Vector3(-side * 7.0, 6.3, -side * 2.8 + 0.3 * k)], 0.04, 0.03, Color("efe6d0"), 5)
		s.layer = Sculpt.Layer.GLOW
		s.ball(Vector3(0.26, 0.5, 0.26), Vector3(0, 1.6, 0), Color(2.2, 1.2, 0.45), 0.05, 2)
		s.commit(shown)
		var knot := OrchardTarget.make(self, "Silk Knot", f("knot_health"), at, shown)
		knot.sound = "widow_snap"
		knot.chips = Color("d8ccb2")
		get_parent().add_child(knot)
		track(knot)
		knots.append(knot)
	call_out("The Last Stitch! She hangs out of reach. Break both silk knots.", Color(1.0, 0.85, 0.6))


func open_knots() -> int:
	return knots.filter(func(t: Variant) -> bool: return is_instance_valid(t) and not (t as OrchardTarget).is_dead).size()


func _hang(_delta: float) -> void:
	if open_knots() == 0:
		knots.clear()
		look().climb(false, 0.35)
		_land(Doing.OPEN, f("open_seconds"))
		pose_tell(&"stumble")
		timers[&"race"] = maxf(timers[&"race"], f("open_seconds") + 1.0)
		timers[&"drop"] = maxf(timers[&"drop"], f("open_seconds") + 6.0)
		call_out("She falls! Hit her now.", Color(0.7, 1.0, 0.7))
		return
	if timers[&"stitch"] <= 0.0:
		timers[&"stitch"] = f("stitch_gap")
		var who := random_member()
		if who != null:
			pose_tell(&"stitch")
			Fx.sound(get_parent(), "widow_taut", who.global_position, 0.0)
			track(Telegraph.circle(get_parent(), who.global_position, f("stitch_radius"), f("stitch_cast"), _sew))
	if timers[&"lings"] <= 0.0:
		timers[&"lings"] = f("lings_gap")
		for k in int(f("lings")):
			if _spawned.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x is Spiderling).size() >= int(f("lings_most")):
				break
			var s := Spiderling.make(self, arena_center + Vector3(randf_range(-6, 6), 0.1, randf_range(-6, 6)))
			get_parent().add_child(s)
			s.in_combat = true
			s.spawn_position = s.position
			track(s)


func _sew(t: Telegraph) -> void:
	Fx.streak(get_parent(), arena_center + Vector3.UP * 6.3, t.global_position, Color("f2ead6"), 0.1, 0.5)
	Fx.sound(get_parent(), "widow_snap", t.global_position, 0.0)
	for m in hit_all_in(t, dmg(f("stitch_damage")), &"physical", "Last Stitch"):
		m.root(f("stitch_seconds"))
		m.tell("Stitched to the floor!", Color(1.0, 0.8, 0.6))


# ---------------------------------------------------------------- borrowed seconds (WU9)

func _borrow_seconds(who: Player) -> void:
	timers[&"lanes"] = roll("lanes_gap")
	timers[&"race"] = maxf(timers[&"race"], f("lanes_cast") + 2.0)
	doing = Doing.LANES
	look().stopped = true
	_lanes = plan_lanes(who.global_position)
	for lane in _lanes:
		var root := Node3D.new()
		var s := Sculpt.new(7)
		s.layer = Sculpt.Layer.GLOW
		for k in 5:
			var x := (k - 2) * f("lane_width") * 0.23
			s.box(Vector3(0.05, 0.05, 1.0), Vector3(x, 0.3 + 0.5 * (k % 2), -0.5), Color(1.5, 1.3, 0.8) if k % 4 else Color(2.2, 0.8, 0.3))
		s.commit(root, 0.0, 1.8, false)
		# And a pale band on the floor, as wide as the lane.
		var band := MeshInstance3D.new()
		var flat := PlaneMesh.new()
		flat.size = Vector2(f("lane_width"), 1.0)
		band.mesh = flat
		var pale := StandardMaterial3D.new()
		pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pale.albedo_color = Color(1.0, 0.95, 0.85, 0.3)
		band.material_override = pale
		band.position = Vector3(0, 0.05, -0.5)
		root.add_child(band)
		get_parent().add_child(root)
		root.global_position = lane[0]
		root.look_at(lane[1])
		root.scale.z = 0.05
		track(root)
		_shown.append(root)
	_gray = CanvasLayer.new()
	_gray.layer = -1
	var all := ColorRect.new()
	all.set_anchors_preset(Control.PRESET_FULL_RECT)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/scenery/stolen_time.gdshader")
	all.material = m
	_gray.add_child(all)
	get_parent().add_child(_gray)
	track(_gray)
	Fx.sound(get_parent(), "orchard_stop", center(), 3.0)
	start_cast("Borrowed Seconds", f("lanes_cast"), false, _snap_shut)


## Four lanes from wall to wall: one through a point, one across it, and two more that leave room between.
func plan_lanes(at: Vector3) -> Array[PackedVector3Array]:
	var half := f("wall") + 1.0
	var to := at - arena_center
	var gap := f("lane_width") + f("lane_room")
	var found: Array[PackedVector3Array] = []
	for axis in 2:
		var first := clampf(to.x if axis == 0 else to.z, -half + 1.5, half - 1.5)
		var other := first + gap * (1.0 if first < 0.0 else -1.0) * randf_range(1.0, 1.5)
		for x: float in [first, other]:
			if axis == 0:
				found.append(PackedVector3Array([arena_center + Vector3(x, 0, -half), arena_center + Vector3(x, 0, half)]))
			else:
				found.append(PackedVector3Array([arena_center + Vector3(-half, 0, x), arena_center + Vector3(half, 0, x)]))
	return found


func in_lane(at: Vector3, room: float = 0.0) -> bool:
	return _lanes.any(func(l: PackedVector3Array) -> bool:
		var p := Vector2(at.x, at.z)
		return p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(l[0].x, l[0].z), Vector2(l[1].x, l[1].z))) < f("lane_width") * 0.5 + room)


## Only the threads move.
func _creep() -> void:
	var t := 1.0 - cast_remaining / f("lanes_cast")
	for k in _shown.size():
		if is_instance_valid(_shown[k]):
			_shown[k].scale.z = maxf(0.05, _lanes[k][0].distance_to(_lanes[k][1]) * minf(1.0, t * 1.25))


func _snap_shut() -> void:
	look().stopped = false
	if is_instance_valid(_gray):
		_gray.queue_free()
	Fx.sound(get_parent(), "widow_snap", center(), 6.0)
	for l in _lanes:
		Fx.streak(get_parent(), l[0] + Vector3.UP * 0.7, l[1] + Vector3.UP * 0.7, Color("fff2d8"), 0.5, 0.4)
	for m in party():
		if in_lane(m.global_position):
			m.take_damage(dmg(f("lane_damage")), &"physical", "Borrowed Seconds")
	for n in _shown:
		if is_instance_valid(n):
			n.queue_free()
	_shown.clear()
	_lanes.clear()
	doing = Doing.REST
	_rest = f("lanes_rest")


# ---------------------------------------------------------------- the last candle (WU10)

func _keep_dark(delta: float) -> void:
	if unravelling and lit > 0 and timers.get(&"candle", 1.0) <= 0.0:
		timers[&"candle"] = f("candle_gap")
		lit -= 1
		candles[lit].visible = false
		Fx.sound(get_parent(), "widow_snap", candles[lit].global_position, -8.0)
		if lit == 0:
			call_out("The last candle goes out.", Color(1.0, 0.4, 0.3))
			for m in party():
				m.take_damage(dmg(f("dark_damage")), &"shadow", "The Dark")
			lit = candles.size()
			for c in candles:
				c.visible = true
	var share := float(lit) / maxf(1.0, candles.size()) if unravelling else 1.0
	for l: Light3D in _lights:
		if is_instance_valid(l):
			l.light_energy = move_toward(l.light_energy, _lights[l] * (0.12 + 0.88 * share), delta * 3.0)


# ---------------------------------------------------------------- the rest

func take_hit(hit: HitInfo) -> void:
	if not is_up():
		super.take_hit(hit)


func incoming_damage_multiplier(hit: HitInfo) -> float:
	return super.incoming_damage_multiplier(hit) * (1.0 + f("open_more") if doing == Doing.OPEN else 1.0)


func desired_velocity() -> Vector3:
	if doing != Doing.FIGHT or not is_engaged or is_dead or is_casting():
		return Vector3.ZERO
	var who := attack_target()
	if who == null:
		return Vector3.ZERO
	var to := (who.global_position - global_position).slide(Vector3.UP)
	return to.normalized() * move_speed if to.length() > reach * 0.9 else Vector3.ZERO


func knockback(_from: Vector3, _strength: float) -> void:
	pass


func pull_toward(_point: Vector3, _seconds: float) -> void:
	pass


func can_take_arcs() -> bool:
	return not is_up()


func can_tab_to() -> bool:
	return not is_up()


func is_in_aim() -> bool:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if is_dead or is_up() or me == null or me.camera == null:
		return false
	var to := center() - me.camera.global_position
	return rad_to_deg((-me.camera.global_basis.z).angle_to(to)) < rad_to_deg(atan2(body_radius, to.length())) + 1.0 and sees(me)


func _cleanup() -> void:
	super._cleanup()
	threads.clear()
	knots.clear()
	poison.clear()
	_lanes.clear()
	_shown.clear()
	_race = null
	_gray = null
	_has_drop = false
	unravelling = false
	lit = candles.size()
	for c in candles:
		c.visible = true
	for l: Light3D in _lights:
		if is_instance_valid(l):
			l.light_energy = _lights[l]
	if model != null:
		look().stopped = false


func _die() -> void:
	super._die()
	if slowed == 0:
		event.emit(&"not_a_thread", {})
		call_out("Not a Thread! Her silk never held you.", Color(1.0, 0.85, 0.3))


func _on_reset() -> void:
	global_position = home
	rotation.y = PI
	collision_layer = LAYER_ENEMY
	slowed = 0
	_stitched = 0
	doing = Doing.FIGHT
	look().climb(false, 0.1)
	look().cancel_tells()
