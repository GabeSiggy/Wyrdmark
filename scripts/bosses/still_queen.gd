class_name StillQueen
extends BossBase
## Queen Aerona, the last boss of Glassmere (specs/glassmere/queen.md QA1 to QA15). She stops time, hangs
## her blows in the air and lets time go on. Numbers: data/dungeons/glassmere/bosses/queen.tres.
## One player for now.

## Time stops or goes on, for the leaves and everything else that isn't hers.
signal time_stopped(on: bool)

const DATA := preload("res://data/dungeons/glassmere/bosses/queen.tres")
enum Doing { ASLEEP, RISING, FIGHT, BUSY, LYING, STOPPED, TURNING, MERCY }
const PALE := Color("cfe6e2")
const WARM := Color("ffb04a")
## Every boss whose Hour can be taken.
const HOURS: Dictionary[StringName, String] = {&"hart": "the Briar Hart's Hour", &"nessa": "Nessa's Hour", &"orchard": "the Orchardist's Hour", &"kiln": "the Kiln's Hour", &"widow": "the Widow's Hour"}

var doing: Doing = Doing.ASLEEP
var home: Vector3
## Which bosses are dead: each gives one Hour for each try. The forest fills this in.
var dead_bosses: Array[StringName] = []
var hours: Array[StringName] = []
var spent: int = 0
## Who keeps moving while time stands still.
var moving: Array[Player] = []
## The forest turns the world over and then calls final_stand(). Without one the floor stays where it is.
var turn_over: Callable
## The last stand has begun, and where: you start again from there.
var stood: bool = false
var blows: Array[Dictionary] = []
var trees: Array[Node3D] = []
var ghosts: Dictionary[Player, Vector3] = {}
var hand: QueensHand
var haste: float = 1.0
var _left: float = 0.0
var _held: Dictionary[Player, Vector3] = {}
var _banked: float = 0.0
var _recent: Array[Vector2] = []
var _walked: Dictionary[Player, Array] = {}
var _offer: HourOffer
var _gray: CanvasLayer
var _leaf_way := Vector3.ZERO
var _leaf_left: float = 0.0
var _leaf_tick: float = 0.0
var _leaf_shown: Array[Node3D] = []
var _storm: bool = false
var _broken: bool = false
var _last_time: float = 0.0
var _bells: int = 0
var _snow: CPUParticles3D


static func place(level: Node, at: Vector3) -> StillQueen:
	var b := StillQueen.new()
	b.setup(DATA)
	b.home = at + Vector3(0, 0, -10)
	b.position = b.home
	b.rotation.y = PI
	b.arena_center = at
	b.arena_radius = b.f("arena")
	b.ring_seal = b.f("arena")
	level.add_child(b)
	b.collision_layer = 0
	return b


func _make_model() -> CharacterModel:
	return QueenModel.new().build()


func look() -> QueenModel:
	return model as QueenModel


func phase_name() -> String:
	return ["The hour stops", "Yesterday", "Winter comes"][phase - 1]


func status_text() -> String:
	var told := super.status_text() + "   Hours: %d" % hours.size()
	if doing == Doing.STOPPED:
		told += "   TIME STANDS STILL"
	return told


# ---------------------------------------------------------------- the fight

func _start_timers() -> void:
	hours = dead_bosses.duplicate()
	spent = 0
	look().watched = player()
	timers[&"step"] = roll("step_gap")
	timers[&"robe"] = f("robe_gap")
	if stood:
		_start_last_stand()
		return
	timers[&"still"] = roll("first_still")
	timers[&"palm"] = roll("first_palm")
	timers[&"leaves"] = roll("first_leaves")
	timers[&"back"] = INF
	timers[&"other"] = INF
	timers[&"borrow"] = INF
	doing = Doing.RISING
	pose_tell(&"rise", {"speed": 1.0})
	Fx.sound(get_parent(), "queen_rise", center(), 4.0)
	Fx.spray(get_parent(), global_position + Vector3.UP, Color("8d7a5c"), 60, 9.0, true, 1.4)
	start_cast("She rises", f("rise_seconds"), false, func() -> void:
		collision_layer = LAYER_ENEMY
		doing = Doing.FIGHT
		call_out("She stops time. Watch where she hangs her blows, and in which order.", PALE))


func _boss_tick(delta: float, p: Player) -> void:
	_remember()
	_rain(delta)
	_sink_deep()
	var who := aim_target(p)
	look().watched = who
	match doing:
		Doing.FIGHT:
			_next_phase(who)
			if doing == Doing.FIGHT:
				_choose(delta, who)
		Doing.LYING:
			_left -= delta
			if _left <= 0.0:
				_take_hand()
				_be_calm()
		Doing.STOPPED:
			_stand_still(delta)
		Doing.MERCY:
			_ring_bells(delta)


func _next_phase(who: Player) -> void:
	if is_casting():
		return
	if phase == 1 and health <= max_health * f("phase_two"):
		phase = 2
		timers[&"back"] = roll("first_back")
		timers[&"other"] = roll("first_other")
		timers[&"borrow"] = roll("first_borrow")
		timers[&"palm"] = INF
		call_out("The lake remembers. Yesterday reaches down.", PALE)
	elif phase == 2 and health <= max_health * f("phase_three") + 1.0:
		_let_go_of_the_world(who)
	elif phase == 3 and health <= max_health * f("last_at") + 1.0:
		_last_minute()
	if phase == 3 and doing == Doing.FIGHT:
		haste = 1.0 + f("faster") * (1.0 + floorf((fight_time() - _last_time) / f("faster_every")))


## One thing at a time, the biggest first.
func _choose(delta: float, who: Player) -> void:
	for id: StringName in timers:
		timers[id] -= delta * (haste - 1.0)
	if is_casting():
		return
	if phase < 3:
		_turn(who, delta)
	if timers[&"still"] <= 0.0 and _leaf_left <= 0.0:
		_begin_still()
	elif phase == 3 and timers[&"storm"] <= 0.0 and not trees.is_empty():
		_begin_storm()
	elif phase == 3 and timers[&"forest"] <= 0.0:
		_drop_forest(who)
	elif timers[&"other"] <= 0.0:
		_other_hand(who)
	elif timers[&"back"] <= 0.0:
		_turn_back()
	elif timers[&"borrow"] <= 0.0:
		_borrow(who)
	elif timers[&"palm"] <= 0.0:
		_open_hand(who)
	elif timers[&"leaves"] <= 0.0 and timers[&"still"] > f("leaf_cast") + f("leaf_seconds"):
		_begin_leaves(who)
	elif timers[&"step"] <= 0.0:
		_step()


func _quick(seconds: float) -> float:
	return seconds / haste


func _be_calm() -> void:
	doing = Doing.FIGHT
	pose_tell(&"calm")


func _busy(title: String, seconds: float, then: Callable) -> void:
	doing = Doing.BUSY
	start_cast(title, _quick(seconds), false, then)


# ---------------------------------------------------------------- always (QA2)

func _turn(who: Player, delta: float) -> void:
	var way := (who.global_position - global_position).slide(Vector3.UP)
	if way.length() < 0.5:
		return
	if rad_to_deg(forward().angle_to(way)) > f("robe_angle") and timers[&"robe"] <= 0.0 and way.length() < f("robe_radius") + 3.0:
		_sweep(who)
		return
	rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), deg_to_rad(f("turn_degrees")) * delta)


func _step() -> void:
	timers[&"step"] = roll("step_gap")
	var at := foot()
	track(Telegraph.circle(get_parent(), at, f("step_radius"), f("step_cast"), func(t: Telegraph) -> void:
		Fx.sound(get_parent(), "queen_step", at, 0.0)
		Fx.ring(get_parent(), at + Vector3.UP * 0.05, Color("9a8a70"), f("step_radius"), 0.5)
		hit_all_in(t, dmg(f("step_damage")), &"physical", "Step")))


## Where her bare foot comes down.
func foot() -> Vector3:
	return global_position if phase == 3 else global_position + forward() * f("foot_ahead")


func _sweep(who: Player) -> void:
	timers[&"robe"] = f("robe_gap")
	var cast := f("robe_cast")
	track(Telegraph.circle(get_parent(), global_position, f("robe_radius"), cast, func(t: Telegraph) -> void:
		Fx.sound(get_parent(), "queen_robe", global_position, 2.0)
		Fx.spray(get_parent(), global_position + Vector3.UP * 0.4, Color("7a5638"), 40, 9.0, true, 0.9)
		for m in hit_all_in(t, dmg(f("robe_damage")), &"physical", "Trailing Robe"):
			m.knockback(global_position, f("robe_push"))))
	var to := (who.global_position - global_position).slide(Vector3.UP)
	create_tween().tween_property(self, "rotation:y", lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0), cast)
	_busy("Trailing Robe", cast, _be_calm)


# ---------------------------------------------------------------- Stillness and the Hours (QA3 to QA6)

func _begin_still() -> void:
	_broken = phase == 3
	timers[&"still"] = roll("broken_gap" if _broken else "still_gap")
	moving.clear()
	pose_tell(&"raise")
	Fx.sound(get_parent(), "queen_hush", center(), 4.0)
	call_out("Stillness!", PALE)
	if not hours.is_empty():
		_offer = HourOffer.new()
		_offer.queen = self
		get_parent().add_child(_offer)
		track(_offer)
	_busy("Broken Stillness" if _broken else "Stillness", f("still_cast"), _stop_time)


func can_spend(p: Player) -> bool:
	return cast_remaining > 0.0 and not hours.is_empty() and not p in moving and doing == Doing.BUSY


func spend_hour(p: Player) -> void:
	if not can_spend(p):
		return
	var which: StringName = hours.pop_front()
	spent += 1
	moving.append(p)
	Fx.sound(get_parent(), "orchard_bell", p.global_position, 2.0)
	Fx.ring(get_parent(), p.global_position + Vector3.UP * 0.1, WARM, 5.0, 0.8)
	call_out("You spend %s. Time can't hold you." % HOURS[which], WARM)


func _stop_time() -> void:
	if is_instance_valid(_offer):
		_offer.queue_free()
	doing = Doing.STOPPED
	_left = f("broken_seconds" if _broken else "still_seconds")
	_banked = 0.0
	for hit in _recent:
		if Game.time - hit.x <= f("held_window"):
			_banked += hit.y * f("held_more")
	_recent.clear()
	_held.clear()
	for m in party():
		if not m in moving:
			_hold(m, _left)
	_go_gray()
	Fx.sound(get_parent(), "orchard_stop", center(), 4.0)
	time_stopped.emit(true)
	var who := player()
	if _broken:
		_hang_trees(who)
	else:
		_plan_blows(who)


func _hold(m: Player, seconds: float) -> void:
	_held[m] = m.global_position
	m.auras.apply(&"stunned", seconds)
	if m.combat != null:
		m.combat.interrupt_own_cast("stopped")


## You can look round, but not move.
func _stand_still(delta: float) -> void:
	_left -= delta
	for m in _held:
		if is_instance_valid(m) and not m.is_dead:
			m.global_position = _held[m]
			m.velocity = Vector3.ZERO
	if not _broken:
		# She hangs them one by one, all through the stop.
		var each := f("still_seconds") / (blows.size() + 0.5)
		for k in blows.size():
			if not blows[k].hung and f("still_seconds") - _left >= each * (k + 0.3):
				_hang_blow(k)
	if _left <= 0.0:
		_go_on()


## Where they will hang: one over you, the others close by, in any order.
func _plan_blows(who: Player) -> void:
	blows.clear()
	var many := int(f("blows"))
	var yours := randi() % many
	for k in many:
		var at := who.global_position
		for tries in 24:
			if k == yours:
				break
			var a := randf() * TAU
			at = who.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(f("blow_near"), f("blow_far"))
			if _flat(at, arena_center) < arena_radius - 3.0 and blows.all(func(b: Dictionary) -> bool: return _flat(b.at, at) > f("blow_radius") * 1.1):
				break
		at.y = arena_center.y
		blows.append({"at": at, "node": null, "hung": false})


func _hang_blow(k: int) -> void:
	var shown := QueenModel.hand(7.0, 0.55)
	# Fingertips at your head, the rest of it above.
	var lifted := Node3D.new()
	lifted.add_child(shown)
	shown.position.y = 3.4
	var ring := MeshInstance3D.new()
	var edge := TorusMesh.new()
	edge.inner_radius = f("blow_radius") - 0.14
	edge.outer_radius = f("blow_radius")
	ring.mesh = edge
	ring.scale.y = 0.15
	ring.position.y = 0.06
	ring.material_override = CharacterModel.see_through(PALE, 0.75, 1.0)
	lifted.add_child(ring)
	var b := OrchardTarget.make(self, "Hanging Blow", f("blow_health"), blows[k].at, lifted)
	b.sound = "queen_break"
	b.chips = PALE
	get_parent().add_child(b)
	b.show_name(false)
	track(b)
	blows[k].node = b
	blows[k].hung = true
	b.cut.connect(func() -> void: lifted.hide())
	Fx.sound(get_parent(), "queen_hang", b.global_position, 1.0 + k)
	Fx.flash(get_parent(), b.global_position + Vector3.UP * 4.0, PALE, 4.0, 9.0, 0.3)


func _go_on() -> void:
	time_stopped.emit(false)
	_ungray()
	_free()
	pose_tell(&"calm")
	Fx.sound(get_parent(), "queen_goes_on", center(), 4.0)
	if _banked > 0.0:
		var late := HitInfo.make(_banked, &"physical", &"", "Held Blow", player())
		_banked = 0.0
		super.take_hit(late)
		if is_dead:
			return
	if _broken:
		doing = Doing.FIGHT
		return
	doing = Doing.BUSY
	var last := 0.0
	for k in blows.size():
		if not _alive(blows[k].node):
			continue
		var b: OrchardTarget = blows[k].node
		b.collision_layer = 0
		last = f("blow_first") + k * f("blow_gap")
		_after(last - f("blow_warn"), func() -> void: _let_fall(blows[k].node if k < blows.size() else null))
	start_cast("Her blows land", last + 0.4, false, func() -> void:
		blows.clear()
		_be_calm())


func _alive(n: Variant) -> bool:
	return is_instance_valid(n) and not (n as EnemyBase).is_dead


func _let_fall(blow: Variant) -> void:
	if not _alive(blow):
		return
	var b: OrchardTarget = blow
	create_tween().tween_property(b._shown.get_child(0), "position:y", 0.0, f("blow_warn")).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var id := b.get_instance_id()
	track(Telegraph.circle(get_parent(), b.global_position, f("blow_radius"), f("blow_warn"), func(t: Telegraph) -> void:
		_strike(t, f("blow_damage"), "Hanging Blow")
		if is_instance_id_valid(id):
			(instance_from_id(id) as OrchardTarget).wither()))


func _strike(t: Telegraph, amount: float, title: String) -> Array[Player]:
	Fx.sound(get_parent(), "queen_palm", t.global_position, 3.0)
	Fx.ring(get_parent(), t.global_position + Vector3.UP * 0.05, PALE, t.radius * 1.4, 0.5)
	Fx.spray(get_parent(), t.global_position + Vector3.UP * 0.3, Color("8d7a5c"), 26, 7.0, true, 0.8)
	return hit_all_in(t, dmg(amount), &"physical", title)


## Something later, unless the fight ends first.
func _after(seconds: float, what: Callable) -> void:
	var tw := create_tween()
	tw.tween_interval(maxf(0.01, seconds))
	tw.tween_callback(func() -> void:
		if is_engaged and not is_dead:
			what.call())
	_waits.append(tw)


var _waits: Array[Tween] = []


func _free() -> void:
	for m in _held:
		if is_instance_valid(m):
			m.auras.remove(&"stunned")
	_held.clear()
	moving.clear()


func _go_gray() -> void:
	_ungray()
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


func _ungray() -> void:
	if is_instance_valid(_gray):
		_gray.queue_free()
	_gray = null


# ---------------------------------------------------------------- the open hand (QA7)

func _open_hand(who: Player) -> void:
	timers[&"palm"] = roll("palm_gap")
	var way := (who.global_position - global_position).slide(Vector3.UP)
	var at := global_position + way.normalized() * clampf(way.length(), f("palm_near"), f("palm_far"))
	at.y = arena_center.y
	rotation.y = atan2(-way.x, -way.z)
	pose_tell(&"reach_up", {"speed": 1.5})
	var cast := f("palm_cast")
	_after(cast * 0.35, func() -> void: pose_tell(&"reach", {"at": at, "speed": 1.6}))
	track(Telegraph.circle(get_parent(), at, f("palm_radius"), cast, func(t: Telegraph) -> void:
		_strike(t, f("palm_damage"), "Open Hand")
		_lay_hand(at)))
	_busy("Open Hand", cast + 0.05, func() -> void: pass)


## It lies there for a moment. That is when you hit it.
func _lay_hand(at: Vector3) -> void:
	doing = Doing.LYING
	_left = f("palm_lies")
	hand = QueensHand.new()
	hand.fill(self, "Her Hand", max_health, at, Node3D.new())
	hand.more = f("hand_more")
	get_parent().add_child(hand)
	track(hand)
	call_out("Her hand lies still. Hit it!", Color(0.7, 1.0, 0.7))


func _take_hand() -> void:
	if is_instance_valid(hand):
		hand.wither()
	hand = null


# ---------------------------------------------------------------- leaves with edges (QA8), and the storm (QA13)

func _begin_leaves(who: Player) -> void:
	timers[&"leaves"] = roll("leaf_gap")
	_storm = false
	var way := (who.global_position - arena_center).slide(Vector3.UP)
	_leaf_way = way.normalized() if way.length() > 1.0 else forward()
	pose_tell(&"reach_up")
	Fx.sound(get_parent(), "queen_leaves", center(), 2.0)
	track(Telegraph.cone(get_parent(), arena_center, _leaf_way, arena_radius, 180.0, f("leaf_cast"), func(_t: Telegraph) -> void: _rain_starts()))
	_busy("Leaf Fall", f("leaf_cast") + 0.05, _be_calm)


func _begin_storm() -> void:
	timers[&"storm"] = roll("storm_gap")
	_storm = true
	pose_tell(&"reach_up")
	Fx.sound(get_parent(), "queen_leaves", center(), 5.0)
	call_out("Leaves with edges! Get behind a fallen tree.", Color(1.0, 0.8, 0.5))
	for t in trees:
		_shelter(t.global_position, _quick(f("storm_cast")) + f("storm_seconds"))
	_busy("Leaf Storm", f("storm_cast"), func() -> void:
		_rain_starts()
		_be_calm())


func _shelter(at: Vector3, seconds: float) -> void:
	var ring := MeshInstance3D.new()
	var edge := TorusMesh.new()
	edge.inner_radius = f("shelter") - 0.25
	edge.outer_radius = f("shelter")
	ring.mesh = edge
	ring.material_override = CharacterModel.see_through(Color("7fe0a0"), 0.8, 2.0)
	get_parent().add_child(ring)
	ring.global_position = at + Vector3.UP * 0.1
	ring.scale.y = 0.3
	track(ring)
	var tw := ring.create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(ring.queue_free)


func _rain_starts() -> void:
	_leaf_left = f("storm_seconds") if _storm else f("leaf_seconds")
	_leaf_tick = 0.0
	var rain := CPUParticles3D.new()
	rain.amount = 420
	rain.lifetime = 1.1
	rain.preprocess = 0.6
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.34, 0.2)
	var look_of := StandardMaterial3D.new()
	look_of.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look_of.cull_mode = BaseMaterial3D.CULL_DISABLED
	look_of.vertex_color_use_as_albedo = true
	leaf.material = look_of
	rain.mesh = leaf
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	var deep := arena_radius if _storm else arena_radius * 0.5
	rain.emission_box_extents = Vector3(arena_radius, 0.5, deep)
	rain.direction = Vector3(0.2, -1, 0.1)
	rain.spread = 8.0
	rain.initial_velocity_min = 13.0
	rain.initial_velocity_max = 17.0
	rain.angle_max = 360.0
	rain.angular_velocity_max = 400.0
	rain.color = Color("d9702a")
	get_parent().add_child(rain)
	rain.global_position = arena_center + Vector3.UP * 15.0 + (Vector3.ZERO if _storm else _leaf_way * deep)
	if not _storm:
		rain.global_rotation.y = atan2(_leaf_way.x, _leaf_way.z)
	track(rain)
	var ground := MeshInstance3D.new()
	ground.mesh = Fx.cone_mesh(360.0 if _storm else 180.0, arena_radius)
	ground.material_override = CharacterModel.see_through(Color("d9702a"), 0.16, 0.4)
	get_parent().add_child(ground)
	ground.global_position = arena_center + Vector3.UP * 0.07
	if not _storm:
		ground.global_basis = Basis.looking_at(_leaf_way)
	track(ground)
	_leaf_shown = [rain, ground]


func in_leaves(at: Vector3) -> bool:
	if _leaf_way == Vector3.ZERO and not _storm:
		return false
	if _storm:
		return not trees.any(func(t: Node3D) -> bool: return is_instance_valid(t) and _flat(t.global_position, at) <= f("shelter"))
	return (at - arena_center).slide(Vector3.UP).dot(_leaf_way) > 0.0


func _rain(delta: float) -> void:
	if _leaf_left <= 0.0 or doing == Doing.STOPPED:
		return
	_leaf_left -= delta
	_leaf_tick -= delta
	if _leaf_tick <= 0.0:
		_leaf_tick = 0.5
		for m in party():
			if in_leaves(m.global_position):
				m.take_damage(dmg(f("storm_damage") if _storm else f("leaf_damage")) * 0.5, &"physical", "Leaves with Edges")
	if _leaf_left <= 0.0:
		for n in _leaf_shown:
			if is_instance_valid(n):
				n.queue_free()
		_leaf_shown.clear()
		if _storm:
			# The trunks have done their work.
			_sink_trees(0)


# ---------------------------------------------------------------- yesterday (QA9 to QA11)

func _remember() -> void:
	for m in party():
		var been: Array = _walked.get_or_add(m, [])
		if been.is_empty() or Game.time - (been[-1] as Vector2).x >= 0.1:
			been.append(Vector2(Game.time, 0.0))
			_places.get_or_add(m, []).append(m.global_position)
		while been.size() > 1 and Game.time - (been[0] as Vector2).x > f("back_seconds"):
			been.pop_front()
			_places[m].pop_front()


var _places: Dictionary[Player, Array] = {}


## Everyone goes back to where they stood. The pale copy shows where that is, and a hand falls on it.
func _turn_back() -> void:
	timers[&"back"] = roll("back_gap")
	pose_tell(&"raise")
	Fx.sound(get_parent(), "queen_back", center(), 4.0)
	call_out("Yesterday! You will stand where your pale copy stands.", PALE)
	ghosts.clear()
	for m in party():
		var been: Array = _places.get(m, [])
		ghosts[m] = been[0] if not been.is_empty() else m.global_position
		var copy := Node3D.new()
		var s := Sculpt.new(3)
		s.layer = Sculpt.Layer.GLOW
		s.lathe([Vector2(0.28, 0.0), Vector2(0.2, 0.7), Vector2(0.3, 1.35), Vector2(0.1, 1.5)], Vector3.ZERO, PALE, 12)
		s.ball(Vector3.ONE * 0.16, Vector3(0, 1.68, 0), PALE, 0.0, 2)
		s.commit(copy)
		get_parent().add_child(copy)
		copy.global_position = ghosts[m]
		track(copy)
		_after(f("back_cast"), copy.queue_free)
		_sky_hand(ghosts[m], f("back_radius"), _quick(f("back_cast")) + f("back_after"), f("back_damage"), "Yesterday's Hand")
	_busy("Turn Back", f("back_cast"), func() -> void:
		for m in ghosts:
			if is_instance_valid(m) and not m.is_dead:
				Fx.streak(get_parent(), m.global_position + Vector3.UP, ghosts[m] + Vector3.UP, PALE, 0.3, 0.5)
				m.global_position = ghosts[m] + Vector3.UP * 0.1
				m.velocity = Vector3.ZERO
		ghosts.clear()
		_be_calm())


## A pale hand from the forest above.
func _sky_hand(at: Vector3, wide: float, seconds: float, amount: float, title: String) -> void:
	at.y = arena_center.y
	var arm := QueenModel.hand(20.0)
	get_parent().add_child(arm)
	track(arm)
	arm.global_position = at + Vector3.UP * 60.0
	var tw := arm.create_tween()
	tw.tween_property(arm, "global_position:y", at.y + 7.0, seconds * 0.75).set_trans(Tween.TRANS_SINE)
	tw.tween_property(arm, "global_position:y", at.y - 0.4, seconds * 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.5)
	tw.tween_property(arm, "global_position:y", at.y + 70.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(arm.queue_free)
	track(Telegraph.circle(get_parent(), at, wide, seconds, func(t: Telegraph) -> void: _strike(t, amount, title)))


func _other_hand(who: Player) -> void:
	timers[&"other"] = roll("other_gap")
	pose_tell(&"reach_up")
	_sky_hand(who.global_position, f("other_radius"), _quick(f("other_cast")), f("other_damage"), "The Other Hand")
	if phase == 3:
		timers[&"forest"] = maxf(timers[&"forest"], f("other_cast") + 1.0)
	_busy("The Other Hand", f("other_cast"), _be_calm)


## The bosses you left alive lend her one attack each.
func _borrow(who: Player) -> void:
	timers[&"borrow"] = roll("borrow_gap")
	var alive: Array = HOURS.keys().filter(func(id: StringName) -> bool: return not id in dead_bosses)
	if alive.is_empty():
		timers[&"borrow"] = INF
		return
	borrow_from(alive.pick_random(), who)


func borrow_from(id: StringName, who: Player) -> void:
	pose_tell(&"reach_up")
	var at := Vector3(who.global_position.x, arena_center.y, who.global_position.z)
	var amount := dmg(f("borrow_damage"))
	var cast := f("borrow_cast")
	var turned := randf() * PI
	var title := ""
	match id:
		&"hart":
			title = "The Hart's Charge"
			var way := (at - global_position).slide(Vector3.UP).normalized()
			track(Telegraph.line(get_parent(), at - way * 30.0, way, 60.0, 5.0, cast, func(t: Telegraph) -> void:
				Fx.sound(get_parent(), "hart_hoof", at, 4.0)
				Fx.streak(get_parent(), at - way * 30.0 + Vector3.UP, at + way * 30.0 + Vector3.UP, Color("c9a06a"), 1.2, 0.5)
				hit_all_in(t, amount, &"physical", title)))
		&"nessa":
			title = "Nessa's Gale"
			track(Telegraph.cone(get_parent(), global_position, at - global_position, 45.0, 50.0, cast, func(t: Telegraph) -> void:
				Fx.sound(get_parent(), "nessa_gale", at, 2.0)
				for m in hit_all_in(t, amount * 0.7, &"physical", title):
					m.knockback(global_position, 13.0)))
		&"orchard":
			title = "The Orchardist's Cuts"
			for k in 3:
				var way := Vector3(cos(turned + k * 1.05), 0, sin(turned + k * 1.05))
				track(Telegraph.line(get_parent(), at - way * 14.0, way, 28.0, 1.8, cast + k * 0.4, func(t: Telegraph) -> void:
					Fx.sound(get_parent(), "orchard_cut", at, 0.0)
					Fx.streak(get_parent(), at - way * 14.0 + Vector3.UP, at + way * 14.0 + Vector3.UP, PALE, 0.3, 0.3)
					hit_all_in(t, amount, &"physical", title)))
		&"kiln":
			title = "The Kiln's Vents"
			for k in 5:
				var a := turned + k * TAU / 4.0
				var spot := at if k == 4 else at + Vector3(cos(a), 0, sin(a)) * 7.5
				track(Telegraph.circle(get_parent(), spot, 3.6, cast, func(t: Telegraph) -> void:
					Fx.sound(get_parent(), "kiln_blast", spot, -4.0)
					Fx.spray(get_parent(), spot, Color("ff8a3a"), 30, 9.0, false, 0.8)
					hit_all_in(t, amount, &"fire", title)))
		&"widow":
			title = "The Widow's Stitch"
			track(Telegraph.circle(get_parent(), at, 4.0, cast * 0.8, func(t: Telegraph) -> void:
				Fx.sound(get_parent(), "widow_snap", at, 2.0)
				for m in hit_all_in(t, amount * 0.5, &"physical", title):
					m.root(2.0)))
	call_out("%s, from a boss you left alive." % title, WARM)
	_busy(title, cast, _be_calm)


# ---------------------------------------------------------------- the world turns over (QA12), the last stand

func _let_go_of_the_world(who: Player) -> void:
	_cleanup()
	_lower_wall()
	ring_seal = 0.0
	doing = Doing.TURNING
	pose_tell(&"raise")
	Fx.sound(get_parent(), "queen_turn", center(), 6.0)
	if turn_over.is_valid():
		turn_over.call(who)
	else:
		_busy("The world lets go", 2.0, func() -> void: final_stand(arena_center + Vector3(0, 0, -14), arena_center, null, arena_radius))
		doing = Doing.TURNING


## You stand on the other lake, and she is a giant. `giant` is her body there, and `at` is her foot.
func final_stand(at: Vector3, middle: Vector3, giant: Node3D, wide: float) -> void:
	stood = true
	home = at
	global_position = at
	arena_center = middle
	arena_radius = wide
	ring_seal = wide
	if giant != null:
		look().adopt(giant)
	_raise_wall()
	_start_last_stand()


func _start_last_stand() -> void:
	phase = 3
	health = minf(health, max_health * f("phase_three"))
	collision_layer = LAYER_ENEMY
	_last_time = fight_time()
	_places.clear()
	_walked.clear()
	for id: StringName in [&"palm", &"leaves", &"back", &"borrow"]:
		timers[id] = INF
	timers[&"still"] = roll("first_broken")
	timers[&"forest"] = roll("first_forest")
	timers[&"storm"] = roll("first_storm")
	timers[&"other"] = roll("first_other")
	_be_calm()
	_let_it_snow()
	call_out("Winter comes. All the time she stole runs out. Strike her foot!", PALE)


func _let_it_snow() -> void:
	if is_instance_valid(_snow) or player() == null:
		return
	_snow = CPUParticles3D.new()
	_snow.amount = 500
	_snow.lifetime = 5.0
	_snow.preprocess = 4.0
	_snow.local_coords = false
	var flake := QuadMesh.new()
	flake.size = Vector2.ONE * 0.07
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	white.albedo_color = Color("e8f1f2")
	flake.material = white
	_snow.mesh = flake
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(22, 1, 22)
	_snow.direction = Vector3(0.15, -1, 0)
	_snow.gravity = Vector3.ZERO
	_snow.initial_velocity_min = 1.8
	_snow.initial_velocity_max = 2.8
	_snow.position.y = 10.0
	player().add_child(_snow)


## Whole trees fall out of the sky, crown first, and stay.
func _drop_forest(who: Player) -> void:
	timers[&"forest"] = roll("forest_gap")
	timers[&"other"] = maxf(timers[&"other"], f("forest_cast") + f("hand_after_trees"))
	pose_tell(&"raise", {"speed": 2.0})
	for k in int(f("trees")):
		_tree(_spot_near(who.global_position, 0.0 if k == 0 else 6.0, 13.0), _quick(f("forest_cast")) + k * 0.3, 0.0, f("tree_radius"), f("tree_damage"), true)
	_busy("Falling Forest", f("forest_cast"), _be_calm)


func _hang_trees(who: Player) -> void:
	for k in int(f("hanging_trees")):
		_tree(_spot_near(who.global_position, 0.0 if k == 0 else 4.0, 14.0), f("broken_seconds") + f("broken_fall"), f("broken_seconds"), f("splinter_radius"), f("splinter_damage"), false)


func _spot_near(at: Vector3, near: float, far: float) -> Vector3:
	var a := randf() * TAU
	var spot := at + Vector3(cos(a), 0, sin(a)) * (randf_range(near, far) if near > 0.0 else 0.0)
	spot.y = arena_center.y
	return spot


func _tree(at: Vector3, seconds: float, hold: float, wide: float, amount: float, stays: bool) -> void:
	var s := Sculpt.new(randi() % 1000)
	s.stuff = Sculpt.Stuff.BARK
	var big := 1.0 if stays else 0.62
	s.tube([Vector3(0, 13.0, 0) * big, Vector3(0.5, 7.0, 0.2) * big, Vector3.ZERO], 0.85 * big, 0.22 * big, Color("1f1814"), 9)
	# Its torn roots, up in the air.
	for k in 7:
		var a := k * 0.9
		var out := Vector3(cos(a), 0, sin(a)) * big
		var root := Vector3(0, 12.8, 0) * big
		s.tube([root - Vector3.UP * 1.4 * big, root + out * 0.9 + Vector3.UP * 0.2, root + out * (2.0 + 0.5 * (k % 3)) + Vector3.UP * (0.9 - 0.5 * (k % 2))], 0.5 * big, 0.03, Color("1a1411"), 6)
	for k in 9:
		var a := k * 2.4
		var from := Vector3(0.2, 1.2 + k * 0.55, 0) * big
		s.tube([from, from + Vector3(cos(a) * 1.9, -0.5, sin(a) * 1.9) * big, from + Vector3(cos(a) * 3.2, 0.3, sin(a) * 3.2) * big], 0.24 * big, 0.02, Color("19130f"), 6)
	var piece := Node3D.new()
	s.commit(piece)
	get_parent().add_child(piece)
	track(piece)
	piece.global_position = at + Vector3.UP * (11.0 if hold > 0.0 else 75.0)
	var tw := piece.create_tween()
	if hold > 0.0:
		tw.tween_interval(hold)
	tw.tween_property(piece, "global_position:y", at.y - 0.4, seconds - hold).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	track(Telegraph.circle(get_parent(), at, wide, seconds, func(t: Telegraph) -> void:
		_strike(t, amount, "A falling tree")
		if stays:
			trees.append(piece)
			_sink_trees(int(f("trees_stay")))
		else:
			_sink_one(piece)))


func _sink_trees(keep: int) -> void:
	while trees.size() > keep:
		_sink_one(trees.pop_front())


func _sink_one(piece: Node3D) -> void:
	if not is_instance_valid(piece):
		return
	var tw := piece.create_tween()
	tw.tween_property(piece, "global_position:y", piece.global_position.y - 15.0, 2.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(piece.queue_free)


# ---------------------------------------------------------------- the last minute (QA14)

func _last_minute() -> void:
	_cleanup()
	cancel_cast()
	doing = Doing.MERCY
	_bells = 0
	_left = f("bell_first")
	pose_tell(&"kneel", {"speed": 0.7})
	_go_gray()
	time_stopped.emit(true)
	_held.clear()
	for m in party():
		_hold(m, f("bell_first") + 1.0)
	Fx.sound(get_parent(), "orchard_stop", center(), 4.0)
	call_out("The last minute. Everything stops.", PALE)


## A bell for every boss you beat. Alone, the first one frees you.
func _ring_bells(delta: float) -> void:
	for m in _held:
		if is_instance_valid(m) and not m.is_dead:
			m.global_position = _held[m]
			m.velocity = Vector3.ZERO
	if _bells >= maxi(1, dead_bosses.size()):
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = f("bell_gap")
	_bells += 1
	Fx.sound(get_parent(), "orchard_bell", center(), 5.0)
	if _bells == 1:
		_free()
		_ungray()
		time_stopped.emit(false)
		call_out("A bell rings for a boss you beat, and frees you. Walk up to her and end it.", WARM)


# ---------------------------------------------------------------- being hit

## She can't be taken past the turn of a phase by one big hit.
func _floor() -> float:
	if phase < 3:
		return max_health * f("phase_three")
	return 0.0 if doing == Doing.MERCY else max_health * f("last_at")


func take_hit(hit: HitInfo) -> void:
	if doing in [Doing.ASLEEP, Doing.RISING, Doing.TURNING]:
		return
	if doing == Doing.STOPPED and not hit.source in moving:
		_banked += hit.amount * (1.0 + f("held_more"))
		return
	if doing == Doing.MERCY and not _held.is_empty():
		return
	_recent.append(Vector2(Game.time, hit.amount))
	while _recent.size() > 60:
		_recent.pop_front()
	super.take_hit(hit)


func incoming_damage_multiplier(hit: HitInfo) -> float:
	var much := super.incoming_damage_multiplier(hit)
	if doing == Doing.STOPPED or doing == Doing.MERCY:
		much *= 1.0 + f("still_more")
	elif looks_at_face(hit.source as Player):
		much *= 1.0 + f("face_more")
	if _floor() > 0.0 and hit.amount * much > health - _floor():
		much = maxf(0.0, health - _floor()) / maxf(1.0, hit.amount)
	return much


func looks_at_face(p: Player) -> bool:
	if p == null or p.camera == null or phase == 3 and not stood:
		return false
	var to := look().face() - p.camera.global_position
	return to.length() > 6.0 and rad_to_deg((-p.camera.global_basis.z).angle_to(to)) < f("face_degrees")


## Close up you hit her foot, from afar the middle of her.
func center() -> Vector3:
	var me := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	var far := _flat(me.global_position, global_position) if me != null else 20.0
	return global_position + Vector3.UP * clampf((far - 6.0) * 0.8, 1.7, 7.5)


func desired_velocity() -> Vector3:
	if doing != Doing.FIGHT or phase == 3 or not is_engaged or is_dead or is_casting():
		return Vector3.ZERO
	var who := attack_target()
	if who == null:
		return Vector3.ZERO
	var to := (who.global_position - global_position).slide(Vector3.UP)
	return to.normalized() * move_speed if to.length() > f("walk_to") else Vector3.ZERO


func knockback(_from: Vector3, _strength: float) -> void:
	pass


func pull_toward(_point: Vector3, _seconds: float) -> void:
	pass


func can_tab_to() -> bool:
	return doing != Doing.ASLEEP


func is_in_aim() -> bool:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if is_dead or me == null or me.camera == null or doing == Doing.ASLEEP:
		return false
	var to := center() - me.camera.global_position
	return rad_to_deg((-me.camera.global_basis.z).angle_to(to)) < rad_to_deg(atan2(body_radius, to.length())) + 1.0


## The shore is border enough: her walls hold you, but you don't see them.
func _raise_wall() -> void:
	super._raise_wall()
	for wall in _walls:
		for shown in wall.find_children("*", "MeshInstance3D", true, false):
			(shown as MeshInstance3D).hide()


## She walks on the lake bed, never above it.
func _sink_deep() -> void:
	if phase < 3:
		global_position.y = arena_center.y


func _cleanup() -> void:
	super._cleanup()
	for tw in _waits:
		if tw != null and tw.is_valid():
			tw.kill()
	_waits.clear()
	if doing == Doing.STOPPED or doing == Doing.MERCY:
		time_stopped.emit(false)
	_free()
	_ungray()
	blows.clear()
	trees.clear()
	ghosts.clear()
	_leaf_shown.clear()
	_leaf_left = 0.0
	_recent.clear()
	hand = null


func _die() -> void:
	doing = Doing.BUSY
	super._die()
	Fx.sound(get_parent(), "queen_ends", center(), 6.0)
	if spent == 0:
		event.emit(&"every_second_counts", {})
		call_out("Every Second Counts! You beat her without an Hour.", Color(1.0, 0.85, 0.3))
	elif spent >= HOURS.size():
		event.emit(&"full_day", {})
		call_out("Full Day! Every Hour spent.", Color(1.0, 0.85, 0.3))


func _on_reset() -> void:
	haste = 1.0
	_places.clear()
	_walked.clear()
	look().still = false
	global_position = home
	hours = dead_bosses.duplicate()
	spent = 0
	if stood:
		# QA15: you start again at the last stand.
		phase = 3
		health = max_health * f("phase_three")
		collision_layer = LAYER_ENEMY
		_be_calm()
		return
	rotation.y = PI
	doing = Doing.ASLEEP
	collision_layer = 0
	pose_tell(&"sunk")
