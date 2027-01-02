class_name LastOrchardist
extends BossBase
## The Last Orchardist (specs/glassmere/orchardist.md LO1 to LO10). Their blows hang in the air and land
## when the clock chimes. They cut where you stand, so you choose where the danger will be.
## Numbers: data/dungeons/glassmere/bosses/orchardist.tres. One player for now.

const DATA := preload("res://data/dungeons/glassmere/bosses/orchardist.tres")
const PICKER := preload("res://data/enemies/picker.tres")
enum Doing { FIGHT, CUT, CHIME, STOLEN, STROKES }

var ground: Callable
var doing: Doing = Doing.FIGHT
var cuts: Array[HangingCut] = []
var trees: Array[AppleTree] = []
var vine: OrchardTarget
## The tree you are grafted to, and for how long.
var grafted_to: AppleTree
var graft_left: float = 0.0
var caught: int = 0
var _swing_in: float = 1.5
var _wide: bool = false
var _aim_at: Vector3
var _locked: bool = false
var _tolls: int = 0
var _mark_in: float = -1.0
var _pickers_sent: int = 0
var _stolen_done: int = 0
var _strokes_made: int = 0
var _strokes_done: bool = false
var _stroke_in: float = 0.0
var _rope: MeshInstance3D
var _gray: CanvasLayer


static func place(level: Node, at: Vector3, p_ground: Callable = Callable()) -> LastOrchardist:
	var b := LastOrchardist.new()
	b.setup(DATA)
	b.ground = p_ground
	b.position = at
	b.arena_center = at
	b.arena_radius = b.f("arena")
	b.ring_seal = b.f("arena")
	level.add_child(b)
	b._plant()
	return b


func _make_model() -> CharacterModel:
	return OrchardistModel.new().build()


func look() -> OrchardistModel:
	return model as OrchardistModel


func _height(at: Vector3) -> Vector3:
	at.y = _floor(at.x, at.z)
	return at


func _floor(x: float, z: float) -> float:
	return ground.call(x, z) if ground.is_valid() else arena_center.y


## Eight trees in two rows. They walk through their own trees, and the branches let them.
func _plant() -> void:
	for side: float in [-7.5, 7.5]:
		for k in 4:
			var t := AppleTree.make(get_parent(), _height(arena_center + Vector3(side, 0, (k - 1.5) * 8.6)), arena_center, trees.size())
			add_collision_exception_with(t.trunk)
			trees.append(t)


func phase_name() -> String:
	return ["Pruning", "The harvest", "Midnight"][phase - 1]


func status_text() -> String:
	var told := super.status_text()
	told += "   Cuts in the air: %d" % cuts.size()
	if phase > 1:
		told += "   Roof: %s" % ("yes" if trees.any(func(t: AppleTree) -> bool: return t.covers) else "no")
	return told


## The orchard has a wall of its own. Only its gates close.
func _raise_wall() -> void:
	if _walls.is_empty():
		for i in door_centers.size():
			_wall_piece(door_centers[i], door_widths[i], deg_to_rad(door_turns[i]))


func _wall_piece(at: Vector3, width: float, turn: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(width, 6.0, 0.6)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 3.0
	body.add_child(shape)
	var s := Sculpt.new(140)
	s.stuff = Sculpt.Stuff.WOOD
	var many := maxi(4, int(width / 0.55))
	for k in many + 1:
		var x := width * (float(k) / many - 0.5)
		s.tube([Vector3(x, -0.2, 0), Vector3(x, 2.9 + 0.3 * sin(k * PI / many), 0)], 0.07, 0.05, s.vary(Color("4b372a"), 0.2), 6)
	for y: float in [0.6, 2.3]:
		s.tube([Vector3(-width * 0.5, y, 0.05), Vector3(0, y + 0.1, 0.05), Vector3(width * 0.5, y, 0.05)], 0.08, 0.08, Color("3a2b21"), 6)
	s.stuff = Sculpt.Stuff.BARK
	for k in 5:
		s.tube([Vector3(-width * 0.5, 0.3 + k * 0.5, 0.1), Vector3(-width * 0.15, 1.4 - k * 0.1, -0.12), Vector3(width * 0.2, 0.9 + k * 0.35, 0.12), Vector3(width * 0.5, 2.5 - k * 0.4, -0.1)], 0.05, 0.02, Color("2c211a"), 5)
	s.commit(body)
	get_parent().add_child(body)
	body.global_position = _height(at)
	body.global_rotation.y = turn
	_walls.append(body)


# ---------------------------------------------------------------- the fight

func _process(delta: float) -> void:
	if not is_engaged and not is_dead and model != null:
		var near := nearest_party_member()
		if near != null and _flat(near.global_position, global_position) < arena_radius * 1.6:
			_turn(near.global_position, delta * 0.3)
	super._process(delta)


func _start_timers() -> void:
	timers[&"cut"] = roll("first_cut")
	timers[&"chime"] = roll("first_chime")
	doing = Doing.FIGHT
	call_out("Their cuts stay in the air until the clock chimes. Be where no line is.", Color(0.8, 0.95, 1.0))


func _boss_tick(delta: float, p: Player) -> void:
	_next_phase()
	_keep_grafted(delta)
	if _mark_in > 0.0:
		_mark_in -= delta
		if _mark_in <= 0.0:
			_mark_branches()
	var who := aim_target(p)
	match doing:
		Doing.FIGHT:
			_stand_and_fight(delta, who)
		Doing.CUT:
			_aim_cut(delta, who)
		Doing.CHIME:
			# One stroke of the bell for every second.
			var toll := 3 - ceili(cast_remaining / f("chime_cast") * 3.0) + 1
			if is_casting() and toll > _tolls:
				_tolls = toll
				pose_tell(&"toll")
				Fx.sound(get_parent(), "orchard_bell", center(), 6.0)
		Doing.STOLEN:
			_steal(who)
		Doing.STROKES:
			_strike_twelve(delta, who)


func _next_phase() -> void:
	if doing != Doing.FIGHT or is_casting():
		return
	if phase < 3 and health <= max_health * f("phase_three"):
		phase = 3
		timers[&"stolen"] = roll("first_stolen")
		timers[&"chime"] = minf(timers[&"chime"], 12.0)
		call_out("Midnight is close. The clock rings when it likes.", Color(0.75, 0.85, 1.0))
		pose_tell(&"toll")
	elif phase == 1 and health <= max_health * f("phase_two"):
		phase = 2
		timers[&"graft"] = roll("first_graft")
		timers[&"chime"] = maxf(timers[&"chime"], 14.0)
		_mark_in = 0.1
		call_out("The lines fade now: remember them. And cut a marked branch, or the apples hit you.", Color(1.0, 0.8, 0.5))
	while _pickers_sent < 2 and phase >= 2 and health <= max_health * f("picker_at_%d" % (_pickers_sent + 1)):
		_pickers_sent += 1
		_send_pickers()


func _turn(to: Vector3, delta: float) -> void:
	var way := to - global_position
	if Vector2(way.x, way.z).length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(-way.x, -way.z), deg_to_rad(f("turn_degrees")) * delta)


func _stand_and_fight(delta: float, who: Player) -> void:
	if is_casting():
		return
	_turn(who.global_position, delta)
	if phase == 3 and not _strokes_done and health <= max_health * f("strokes_at"):
		_twelve_strokes()
		return
	if timers[&"chime"] <= 0.0:
		_chime()
		return
	if phase == 3 and timers[&"stolen"] <= 0.0 and timers[&"chime"] > 1.0:
		_steal_time()
		return
	if phase >= 2 and timers[&"graft"] <= 0.0 and timers[&"chime"] > 5.0:
		_graft(who)
		return
	if timers[&"cut"] <= 0.0 and cuts.size() < int(f("cuts_%d" % phase)) and timers[&"chime"] > 1.5:
		_wind_up_cut()
		return
	_swing_in -= delta
	if _swing_in <= 0.0 and _flat(who.global_position, global_position) <= f("reach") + 0.8:
		_swing_in = f("shears_gap")
		_shears()


func _shears() -> void:
	var cast := f("shears_cast")
	pose_tell(&"shears_up", {"seconds": cast})
	start_cast("Shears", cast, false, Callable())
	track(Telegraph.cone(get_parent(), global_position, forward(), f("shears_range"), f("shears_angle"), cast, func(t: Telegraph) -> void:
		pose_tell(&"shears")
		hit_all_in(t, dmg(f("shears_damage")), &"physical", "Shears"), data.shows_warning(&"shears")))


# ---------------------------------------------------------------- hanging cuts (LO2)

func _wind_up_cut() -> void:
	timers[&"cut"] = roll("cut_gap")
	doing = Doing.CUT
	_wide = not _wide
	_locked = false
	pose_tell(&"wide_up" if _wide else &"long_up", {"seconds": f("cut_cast")})
	start_cast("Hanging Cut", f("cut_cast"), false, func() -> void:
		pose_tell(&"wide" if _wide else &"long")
		_hang(_aim_at, _wide)
		doing = Doing.FIGHT
		_swing_in = maxf(_swing_in, 0.8))


func _aim_cut(delta: float, who: Player) -> void:
	if not _locked:
		_turn(who.global_position, delta * 2.0)
		_aim_at = who.global_position
		_locked = cast_remaining <= f("cut_lock")


## Leaves a cut in the air through a point: straight on from them, or in a wide arc round them.
func _hang(through: Vector3, wide: bool, stays: bool = false) -> HangingCut:
	var me := Vector2(global_position.x, global_position.z)
	var to := Vector2(through.x, through.z) - me
	var far := clampf(to.length(), 3.0, 15.0)
	var way := to.normalized() if to.length() > 0.1 else Vector2(forward().x, forward().z)
	var line := PackedVector2Array()
	if wide:
		for k in 13:
			line.append(me + way.rotated(deg_to_rad(f("cut_arc")) * (k / 12.0 - 0.5)) * far)
	else:
		line.append(me + way * 1.2)
		line.append(_inside(me + way * f("cut_length"), me))
	var c := HangingCut.make(get_parent(), line, f("cut_width"), INF if phase == 1 or stays else f("cut_shows"), _floor)
	track(c)
	cuts.append(c)
	Fx.sound(get_parent(), "orchard_cut", through, 1.0)
	return c


## Cut short at the orchard's wall.
func _inside(to: Vector2, from: Vector2) -> Vector2:
	var middle := Vector2(arena_center.x, arena_center.z)
	for k in 30:
		if to.distance_to(middle) <= arena_radius:
			break
		to = to.move_toward(from, 1.0)
	return to


func _land(c: HangingCut, damage: float) -> void:
	cuts.erase(c)
	for m in party():
		if c.contains(m.global_position):
			caught += 1
			m.take_damage(dmg(damage), &"physical", "Hanging Cut")
	c.land()


# ---------------------------------------------------------------- the Chime and the windfall (LO3, LO4)

func _chime() -> void:
	timers[&"chime"] = roll("chime_gap_late" if phase == 3 else "chime_gap")
	timers[&"cut"] = maxf(timers[&"cut"], f("chime_cast") + f("chime_rest"))
	doing = Doing.CHIME
	_tolls = 0
	pose_tell(&"chime", {"seconds": f("chime_cast")})
	start_cast("The Chime", f("chime_cast"), false, func() -> void:
		pose_tell(&"chimed")
		doing = Doing.FIGHT
		_swing_in = maxf(_swing_in, 1.2)
		for c in cuts.duplicate():
			_land(c, f("cut_damage"))
		if phase >= 2:
			_windfall())


func _windfall() -> void:
	for t in trees:
		t.drop()
	Fx.sound(get_parent(), "orchard_apples", arena_center + Vector3.UP * 3.0, 4.0)
	for m in party():
		if roof_over(m.global_position):
			m.tell("The branch takes the apples.", Color(0.7, 1.0, 0.7))
		else:
			m.take_damage(dmg(f("windfall_damage")), &"physical", "Windfall")
	for t in trees:
		t.clear()
	_mark_in = f("branch_after")


func roof_over(at: Vector3) -> bool:
	return trees.any(func(t: AppleTree) -> bool: return t.shelters(at, f("roof_radius")))


func _mark_branches() -> void:
	var free := trees.filter(func(t: AppleTree) -> bool: return not t.covers and t.branch == null)
	free.shuffle()
	for t: AppleTree in free.slice(0, int(f("branches"))):
		track(t.mark(self))


# ---------------------------------------------------------------- grafting (LO6) and the Pickers (LO7)

func _graft(who: Player) -> void:
	timers[&"graft"] = roll("graft_gap")
	pose_tell(&"graft", {"seconds": f("graft_cast")})
	start_cast("Grafting", f("graft_cast"), false, func() -> void: _tie(who))


func _tie(who: Player) -> void:
	if who == null or who.is_dead:
		return
	for t in trees:
		if grafted_to == null or _flat(t.global_position, who.global_position) < _flat(grafted_to.global_position, who.global_position):
			grafted_to = t
	graft_left = f("graft_seconds")
	var shown := MeshInstance3D.new()
	var s := Sculpt.new(133)
	s.floor_dark = 0.0
	s.stuff = Sculpt.Stuff.BARK
	for k in 5:
		var a := k * 1.3
		s.tube([Vector3(cos(a) * 0.3, 1.1, sin(a) * 0.3), Vector3(cos(a + 1.5) * 0.42, 1.9, sin(a + 1.5) * 0.42), Vector3(cos(a + 3.0) * 0.25, 2.6, sin(a + 3.0) * 0.25)], 0.08, 0.03, s.vary(Color("4c5a2a"), 0.2), 6)
	s.layer = Sculpt.Layer.GLOW
	s.ball(Vector3.ONE * 0.16, Vector3(0, 1.9, 0), Color(1.2, 2.2, 0.5), 0.0, 2)
	shown.mesh = s.mesh()
	vine = OrchardTarget.make(self, "Grafted Vine", f("vine_health"), grafted_to.global_position.lerp(who.global_position, 0.5), shown)
	get_parent().add_child(vine)
	track(vine)
	vine.cut.connect(_untie)
	_rope = MeshInstance3D.new()
	_rope.mesh = CharacterModel.rod(0.06, 0.06, 1.0, 6)
	_rope.material_override = CharacterModel.mat(Color("5c6e30"))
	get_parent().add_child(_rope)
	track(_rope)
	Fx.sound(get_parent(), "orchard_cut", vine.global_position, -4.0)
	call_out("A vine ties you to the tree. Cut it before the Chime!", Color(0.8, 1.0, 0.5))


func _keep_grafted(delta: float) -> void:
	if grafted_to == null:
		return
	graft_left -= delta
	var who := player()
	if graft_left <= 0.0 or who == null or who.is_dead:
		_untie()
		return
	var away := (who.global_position - grafted_to.global_position).slide(Vector3.UP)
	if away.length() > f("graft_length"):
		var held := grafted_to.global_position + away.limit_length(f("graft_length"))
		who.global_position.x = held.x
		who.global_position.z = held.z
	var a := grafted_to.global_position + Vector3.UP * 1.8
	var b := who.global_position + Vector3.UP * 1.0
	if is_instance_valid(vine):
		vine.global_position = _height(a.lerp(b, 0.5))
	if _rope != null and a.distance_to(b) > 0.1:
		var along := (b - a).normalized()
		_rope.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, along)).scaled_local(Vector3(1, a.distance_to(b), 1)), (a + b) * 0.5)


func _untie() -> void:
	grafted_to = null
	graft_left = 0.0
	if is_instance_valid(_rope):
		_rope.queue_free()
	_rope = null
	if is_instance_valid(vine) and not vine.is_dead:
		vine.wither()
	vine = null


func _send_pickers() -> void:
	call_out("A Picker climbs over the wall!" if int(f("pickers")) == 1 else "Pickers climb over the wall!", Color(1.0, 0.75, 0.4))
	for k in int(f("pickers")):
		var a := atan2(global_position.x - arena_center.x, global_position.z - arena_center.z) + PI + k * 0.6
		spawn_add(PICKER, _height(arena_center + Vector3(sin(a), 0, cos(a)) * (arena_radius - 2.0)) + Vector3.UP * 0.2)


# ---------------------------------------------------------------- stolen seconds (LO8)

func _steal_time() -> void:
	timers[&"stolen"] = roll("stolen_gap")
	timers[&"chime"] = clampf(timers[&"chime"], f("stolen_seconds") + 2.5, 14.0)
	doing = Doing.STOLEN
	_stolen_done = 0
	_drain(true)
	Fx.sound(get_parent(), "orchard_stop", center(), 5.0)
	call_out("The clock stands still. Only you and the Orchardist move.", Color(0.8, 0.9, 1.0))
	start_cast("Stolen Seconds", f("stolen_seconds"), false, func() -> void:
		doing = Doing.FIGHT
		_drain(false))


## They are suddenly somewhere else, and another cut hangs where you stand.
func _steal(who: Player) -> void:
	var each := f("stolen_seconds") / (f("stolen_cuts") + 0.5)
	if _stolen_done >= int(f("stolen_cuts")) or f("stolen_seconds") - cast_remaining < each * (_stolen_done + 0.6):
		return
	_stolen_done += 1
	var a := randf() * TAU
	var to := who.global_position
	for k in 12:
		to = who.global_position + Vector3(sin(a + k), 0, cos(a + k)) * f("stolen_far")
		if _flat(to, arena_center) < arena_radius - 2.0:
			break
	Fx.spray(get_parent(), center(), HangingCut.PALE, 24, 5.0, false, 0.5)
	global_position = _height(to)
	face_toward(who.global_position)
	_wide = not _wide
	pose_tell(&"wide" if _wide else &"long")
	_hang(who.global_position, _wide)


func _drain(on: bool) -> void:
	if is_instance_valid(_gray):
		_gray.queue_free()
	_gray = null
	look().stopped = on
	if not on:
		return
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


# ---------------------------------------------------------------- twelve strokes (LO9)

func _twelve_strokes() -> void:
	_strokes_done = true
	_strokes_made = 0
	doing = Doing.STROKES
	for c in cuts.duplicate():
		cuts.erase(c)
		c.queue_free()
	_untie()
	global_position = _height(arena_center)
	Fx.sound(get_parent(), "orchard_bell", center(), 8.0)
	call_out("Twelve strokes! They land in the order they are made. Walk one step behind.", Color(1.0, 0.85, 0.5))
	start_cast("Twelve Strokes", f("strokes_seconds"), false, func() -> void: _stroke_in = f("stroke_wait"))


func _strike_twelve(delta: float, who: Player) -> void:
	if is_casting():
		_turn(who.global_position, delta * 3.0)
		if f("strokes_seconds") - cast_remaining >= f("strokes_seconds") / f("strokes") * (_strokes_made + 0.5) and _strokes_made < int(f("strokes")):
			_strokes_made += 1
			pose_tell(&"long")
			face_toward(who.global_position)
			_hang(who.global_position, false, true)
		return
	_stroke_in -= delta
	if _stroke_in > 0.0:
		return
	if cuts.is_empty():
		doing = Doing.FIGHT
		timers[&"chime"] = maxf(timers[&"chime"], 9.0)
		timers[&"stolen"] = maxf(timers[&"stolen"], 7.0)
		return
	_stroke_in = f("stroke_gap")
	Fx.sound(get_parent(), "orchard_bell", center(), 0.0)
	pose_tell(&"toll")
	_land(cuts[0], f("stroke_damage"))
	if not cuts.is_empty():
		cuts[0].warn()


# ---------------------------------------------------------------- the rest

func _wants_to_move() -> bool:
	return doing == Doing.FIGHT


## Straight at you, through their own trees.
func desired_velocity() -> Vector3:
	if doing != Doing.FIGHT or not is_engaged or is_dead or is_casting():
		return Vector3.ZERO
	var who := attack_target()
	if who == null:
		return Vector3.ZERO
	var to := (who.global_position - global_position).slide(Vector3.UP)
	return to.normalized() * move_speed if to.length() > reach * 0.9 else Vector3.ZERO


func is_in_aim() -> bool:
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if is_dead or me == null or me.camera == null:
		return false
	var to := center() - me.camera.global_position
	return rad_to_deg((-me.camera.global_basis.z).angle_to(to)) < rad_to_deg(atan2(body_radius + 0.3, to.length())) + 2.0 and sees(me)


func _cleanup() -> void:
	super._cleanup()
	cuts.clear()
	_untie()
	_gray = null
	if model != null:
		look().stopped = false
	for t in trees:
		t.covers = false
		t.clear()


func _die() -> void:
	super._die()
	for t in trees:
		t.drop()
	Fx.sound(get_parent(), "orchard_apples", arena_center, 4.0)
	if caught == 0:
		event.emit(&"green_fingers", {})
		call_out("Green Fingers! No hanging cut ever touched you.", Color(1.0, 0.85, 0.3))


func _on_reset() -> void:
	caught = 0
	_mark_in = -1.0
	_pickers_sent = 0
	_strokes_done = false
	doing = Doing.FIGHT
	look().cancel_tells()
